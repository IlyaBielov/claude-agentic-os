import { describe, expect, mock, test } from 'claude-code/testing'

import { ago, artifactKey, fitHunks, flagFiles, mergeDiff, parseDiff, parseNameStatus, parseNumstat, phaseKey, rootOf, transcriptKey, typedPhaseKey } from '../hooks/register'
import { gateOf, isPlanned, parseConflicts, parseServe, parseFixRound, parseOpenQuestions, parsePhase, parsePort, parsePr, parseReview, parseTamper, parseTitle, parseVerify, scopeTokens } from '../hooks/ticket'
import { commonDir, firstChangedLine, fit, layoutFiles, ratioBar, sizeBar, step } from '../hooks/layout'
import type { DiffFile, TicketInfo } from '../types'

const RAW = [
  'diff --git a/src/a.ts b/src/a.ts',
  'index 1..2 100644',
  '--- a/src/a.ts',
  '+++ b/src/a.ts',
  '@@ -1,2 +1,2 @@',
  ' keep',
  '-old',
  '+new',
  'diff --git a/gone.ts b/gone.ts',
  'deleted file mode 100644',
  '--- a/gone.ts',
  '+++ /dev/null',
  '@@ -1 +0,0 @@',
  '-bye',
  '',
].join('\n')

describe('parseDiff', () => {
  test('one entry per file with counts, status and hunks', async () => {
    const files = parseDiff(RAW)
    expect(files.map(f => [f.path, f.status, f.added, f.removed])).toEqual([
      ['src/a.ts', 'M', 1, 1],
      ['gone.ts', 'D', 0, 1],
    ])
    expect(files[0]?.hunks).toBe('@@ -1,2 +1,2 @@\n keep\n-old\n+new')
  })

  test('a deleted binary and an irreversible delete are D, not M', async () => {
    const raw = [
      'diff --git a/img/1 b/img/1',
      'deleted file mode 100644',
      'index 3f2..000',
      'Binary files a/img/1 and /dev/null differ',
      'diff --git a/huge.svg b/huge.svg',
      'deleted file mode 100644',
      'index 9a1..000',
      '',
    ].join('\n')
    expect(parseDiff(raw).map(f => [f.path, f.status])).toEqual([['img/1', 'D'], ['huge.svg', 'D']])
  })

  test('the file list and counts come from name-status + numstat, hunks from the body', async () => {
    const names = parseNameStatus('M\0src/a.ts\0D\0Order/Step 3/house.svg\0D\0img/1\0')
    const counts = parseNumstat('1\t1\tsrc/a.ts\0' + '0\t9\tOrder/Step 3/house.svg\0' + '-\t-\timg/1\0')
    const files = mergeDiff(parseDiff(RAW).slice(0, 1), names, counts)
    expect(files.map(f => [f.path, f.status, f.added, f.removed, f.isBinary])).toEqual([
      ['src/a.ts', 'M', 1, 1, false],
      ['Order/Step 3/house.svg', 'D', 0, 9, false],
      ['img/1', 'D', 0, 0, true],
    ])
    expect(files[0]?.hunks).toBe('@@ -1,2 +1,2 @@\n keep\n-old\n+new')
    // foreign output (a mock, a failed call) leaves the parsed diff as is
    expect(mergeDiff(parseDiff(RAW), parseNameStatus(RAW), parseNumstat(RAW))).toEqual(parseDiff(RAW))
  })
})

describe('fitHunks', () => {
  test('keeps whole hunks under the cap', async () => {
    const two = '@@ -1 +1 @@\n-a\n+b\n@@ -9 +9 @@\n-c\n+d'
    expect(fitHunks(two, 1000)).toEqual({ text: two, isCut: false })
    expect(fitHunks(two, 20)).toEqual({ text: '@@ -1 +1 @@\n-a\n+b', isCut: true })
  })

  test('cuts an oversize first hunk and recounts its header', async () => {
    const big = ['@@ -1,4 +1,4 @@', ' x', '-y', '+z', ' w'].join('\n')
    expect(fitHunks(big, 23)).toEqual({ text: '@@ -1,2 +1,1 @@\n x\n-y', isCut: true })
  })

  test('strips control characters Code refuses', async () => {
    expect(fitHunks('@@ -1 +1 @@\n-a\r\n+b\u001b[0m', 1000).text).toBe('@@ -1 +1 @@\n-a\n+b[0m')
  })
})

for (const surface of ['terminal', 'desktop'] as const) {
  test(`pane shows the edited repo's diff on ${surface}`, async ($, on) => {
    const time = mock.clock(on)
    const repo = '/w/.worktrees/ISTL-1'
    let launched: readonly string[] = []
    on('env.get', async () => ({ value: '/home/me' }) as never)
    on('process.run', async (_$, e) => {
      if (e.argv[0] === 'webstorm') launched = e.argv
      const args = e.argv.slice(3).join(' ')
      const out =
        args === 'rev-parse --show-toplevel' ? `${repo}\n`
        : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/ISTL-1\n'
        : args.startsWith('diff HEAD') ? RAW
        : ''
      return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
    })
    on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

    await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'old', new_string: 'new' } as never)
    await time.advance(400)

    const ui = await $.ui.mount({ plugin: 'dev-hud', surface, component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } as never })
    expect(await ui.find({ type: 'Text', text: /2 файли/ })).toBeTruthy()
    // two small files: every diff is inline under the list
    expect(await ui.find({ type: 'Code', text: /\+new/ })).toBeTruthy()
    // a row opens the file view (root files list first); next wraps around
    await ui.press({ key: 'f:src/a.ts' })
    expect(await ui.find({ type: 'Text', text: '2 з 2' })).toBeTruthy()
    expect(await ui.find({ type: 'Code', text: /\+new/ })).toBeTruthy()
    await ui.press({ key: 'next' })
    expect(await ui.find({ type: 'Text', text: '1 з 2' })).toBeTruthy()
    expect(await ui.find({ type: 'Code', text: /-bye/ })).toBeTruthy()
    // o hands the file to the IDE at its first changed line
    await ui.press({ key: 'ide' })
    expect(launched).toEqual(['webstorm', '--line', '1', `${repo}/gone.ts`])
    await ui.press({ key: 'list' })
    expect(await ui.find({ type: 'Button', key: 'f:src/a.ts' })).toBeTruthy()
  })
}

const answerGit = (on: Parameters<Parameters<typeof test>[1] & ((...a: never[]) => unknown)>[1] | any, toplevel: (cwd: string) => string | null) =>
  on('process.run', async (_$: unknown, e: { argv: readonly string[] }) => {
    const cwd = e.argv[2] ?? ''
    const args = e.argv.slice(3).join(' ')
    const top = toplevel(cwd)
    const ok = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
    if (e.argv[0] === 'sh') return ok('.claude/work/ISTL-2/state.md\n')
    if (args === 'rev-parse --show-toplevel') return top === null ? { value: { exitCode: 128, stdout: '', stderr: 'not a repo', isStdoutTruncated: false, isStderrTruncated: false } } : ok(`${top}\n`)
    if (args === 'rev-parse --abbrev-ref HEAD') return ok('feature/x\n')
    if (args.startsWith('diff HEAD')) return ok(RAW)
    return ok('')
  })

const paneShows = async ($: any, text: string) => {
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } })
  return (await ui.find({ type: 'Text', text })) !== undefined
}

test('a typed /dev-<phase> KEY switches the pane to that worktree', async ($, on) => {
  const time = mock.clock(on)
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/') ? cwd : null))

  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-implement ISTL-7' } as never)
  expect(await paneShows($, 'ISTL-7')).toBe(true)
})

test('an artifact written in work/<KEY>/ keeps the ticket, never the OS repo it sits in', async ($, on) => {
  const time = mock.clock(on)
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  // the root is a repo too (the Agentic OS); work/ is ignored in it
  on('process.run', async (_$: unknown, e: { argv: readonly string[] }) => {
    const cwd = e.argv[2] ?? ''
    const args = e.argv.slice(3).join(' ')
    const ok = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
    if (args === 'rev-parse --show-toplevel') return ok(cwd.startsWith('/w/.worktrees/ISTL-7') ? '/w/.worktrees/ISTL-7\n' : '/w\n')
    if (args.startsWith('check-ignore') && args.includes('/w/scratch/')) return ok('/w/scratch/x.md\n')
    if (args.startsWith('diff HEAD')) return ok(RAW)
    return ok('')
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Write', file_path: '/w/.claude/work/ISTL-7/plan.md', content: 'x' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: 'ISTL-7' })).toBeTruthy()
  // an ignored file elsewhere in the root moves nothing
  await $.tool.call({ tool: 'Write', file_path: '/w/scratch/x.md', content: 'x' } as never)
  await time.advance(400)
  expect(await ui.find({ type: 'Text', text: 'ISTL-7' })).toBeTruthy()
})

test('an edit in the OS repo mid-ticket leaves the board on the ticket; /dev-hud <path> shows the repo', async ($, on) => {
  const time = mock.clock(on)
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('command.run', async () => ({ text: '' }) as never)
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/ISTL-7') ? '/w/.worktrees/ISTL-7' : '/w'))
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.prompt.submit({ text: '/dev-e2e ISTL-7' } as never)
  // the verify agent writes the ticket's pending test into the suite, tracked by the root repo
  await $.tool.call({ tool: 'Write', file_path: '/w/.claude/e2e/cap/ISTL-7.pending.spec.ts', content: 'x' } as never)
  await time.advance(400)
  expect(await paneShows($, 'ISTL-7')).toBe(true)

  const out = await $.command.run({ command: 'dev-hud', args: '.' } as never)
  expect((out as { text: string }).text).toBe('Панель: w, порівняння з HEAD.')
  // a bare /dev-hud keeps the repo the person picked
  const again = await $.command.run({ command: 'dev-hud', args: '' } as never)
  expect((again as { text: string }).text).toBe('Панель: w, порівняння з HEAD.')
  expect((await $.command.run({ command: 'dev-hud', args: 'ISTL-7' } as never) as { text: string }).text).toBe('Панель: ISTL-7, порівняння з HEAD.')
})

const leftOnRoot = (on: any) => {
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('command.register', async () => ({ value: undefined }) as never)
  on('command.run', async () => ({ text: '' }) as never)
  on('session.start', async () => ({ cwd: '/w' }) as never)
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/ISTL-7') ? '/w/.worktrees/ISTL-7' : '/w'))
  on('session.messages', async () => ({
    value: [
      { role: 'user', text: '<command-name>/dev-research</command-name> <command-args>ISTL-7</command-args>', toolUses: [] },
      { role: 'assistant', text: '', toolUses: [{ tool_use_id: 't1', tool: 'Skill', input: { skill: 'dev-plan', args: 'ISTL-7' } }] },
      { role: 'assistant', text: '', toolUses: [{ tool_use_id: 't2', tool: 'Write', input: { file_path: '/w/.claude/work/ISTL-7/plan.md' } }] },
    ],
  }) as never)
  // what the module before this one left: the OS repo, no ticket, no session ticket;
  // the first write of the repo replaces it
  let isLeft = true
  on('state.get', async (_$: unknown, e: unknown, next: (e: unknown) => unknown) => {
    if (isLeft && (e as { key: string }).key === 'repo') return { value: { value: '/w', version: 1 } } as never
    return next(e)
  })
  on('state.set', async (_$: unknown, e: unknown, next: (e: unknown) => unknown) => {
    if ((e as { key: string }).key === 'repo') isLeft = false
    return next(e)
  })
}

test('a pane an older module left on the OS repo mid-ticket goes back to the ticket on reload', async ($, on) => {
  mock.clock(on)
  leftOnRoot(on)
  await $.session.start({ cwd: '/w' } as never)
  expect(await paneShows($, 'ISTL-7')).toBe(true)
})

test('a bare /dev-hud takes a pane that drifted onto the OS repo back to the session ticket', async ($, on) => {
  mock.clock(on)
  leftOnRoot(on)
  const out = await $.command.run({ command: 'dev-hud', args: '' } as never)
  expect((out as { text: string }).text).toBe('Панель: ISTL-7, порівняння з HEAD.')
  expect(await paneShows($, 'ISTL-7')).toBe(true)
})

test('the transcript names the session ticket by work only, newest first', () => {
  const user = (text: string) => ({ role: 'user', text, toolUses: [] })
  const use = (tool: string, input: Record<string, unknown>) => ({ role: 'assistant', text: '', toolUses: [{ tool, input }] })
  expect(transcriptKey([user('/dev-research ISTL-1'), use('Skill', { skill: 'dev-plan', args: 'ISTL-2' })])).toBe('ISTL-2')
  expect(transcriptKey([use('Skill', { skill: 'dev-plan', args: 'ISTL-2' }), use('Edit', { file_path: '/w/.worktrees/ISTL-3/src/a.ts' })])).toBe('ISTL-3')
  expect(transcriptKey([user('/dev-plan ISTL-2'), use('Write', { file_path: '/w/.claude/work/ISTL-4/plan.md' })])).toBe('ISTL-4')
  // a question, a read, the wrap-up and an OS edit name nothing
  expect(transcriptKey([user('/dev-plan ISTL-2'), user('а що з ISTL-9?'), use('Read', { file_path: '/w/.claude/work/ISTL-9/plan.md' }), use('Skill', { skill: 'dev-exit', args: 'ISTL-9' }), use('Edit', { file_path: '/w/.claude/rules/x.md' })])).toBe('ISTL-2')
  expect(transcriptKey([user('hi')])).toBe(null)
})

test('a session standing inside a worktree still finds the ticket and its worktree', async ($, on) => {
  const time = mock.clock(on)
  on('session.cwd', async () => ({ value: '/w/.worktrees/ISTL-7' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  answerGit(on, cwd => (cwd === '/w/.worktrees/ISTL-7' ? cwd : null))

  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-specs ISTL-7' } as never)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /worktree ще нема/ })).toBeFalsy()
  expect(await ui.find({ type: 'Text', text: /2 файли/ })).toBeTruthy()
})

test('the workspace root is cut from a cwd below it', () => {
  expect(rootOf('/w/.worktrees/ISTL-7')).toBe('/w')
  expect(rootOf('/w/.worktrees/ISTL-7/src/app')).toBe('/w')
  expect(rootOf('/w/.claude/scripts')).toBe('/w')
  expect(rootOf('/w')).toBe('/w')
})

test('a new session opens nothing until a /dev-* command names a ticket', async ($, on) => {
  const time = mock.clock(on)
  let opened = 0
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => { opened++; return { value: { isPlaced: true } } as never })
  on('command.register', async () => ({ value: undefined }) as never)
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/') ? cwd : null))

  on('session.start', async () => ({ cwd: '/w' }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.session.start({ cwd: '/w' } as never)
  // a question about a ticket, the session wrap-up, a KEY-less sweep
  await $.prompt.submit({ text: 'а що там з ISTL-2?' } as never)
  await $.prompt.submit({ text: '/dev-exit ISTL-2' } as never)
  await $.prompt.submit({ text: '/dev-spec-sync' } as never)
  expect(opened).toBe(0)

  await $.prompt.submit({ text: '/dev-research https://ispeedtolead.atlassian.net/browse/ISTL-2' } as never)
  expect(opened).toBe(1)
  expect(await paneShows($, 'ISTL-2')).toBe(true)
})

test('a clean tree with commits on the branch shows the whole branch', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-3'
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    const args = e.argv.slice(3).join(' ')
    const out =
      args === 'rev-parse --show-toplevel' ? `${repo}\n`
      : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/ISTL-3\n'
      : args === 'merge-base origin/main HEAD' ? 'abc123\n'
      : args.startsWith('diff abc123') ? RAW
      : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: 'уся гілка' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /2 файли/ })).toBeTruthy()
})

test('a worktree that is gone closes the pane', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-4'
  let isGone = false
  let closed = 0
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('ui.close', async () => { closed++; return { value: undefined } as never })
  answerGit(on, cwd => (!isGone && cwd.startsWith(repo) ? repo : null))
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)
  on('command.run', async () => ({ text: '' }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  isGone = true
  const out = await $.command.run({ command: 'dev-hud', args: '' } as never)
  expect((out as { text: string }).text).toBe('Цього worktree вже нема.')
  expect(closed).toBe(1)
  expect(await paneShows($, /Поки нема чого показати/ as never)).toBe(true)
})

describe('phase keys', () => {
  test('every /dev-* command but exit names a ticket to follow', async () => {
    expect(phaseKey('dev-implement', 'ISTL-7')).toBe('ISTL-7')
    expect(phaseKey('dev-e2e', 'ISTL-7 --annotate')).toBe('ISTL-7')
    expect(phaseKey('dev-research', 'https://ispeedtolead.atlassian.net/browse/ISTL-7 контекст')).toBe('ISTL-7')
    expect(phaseKey('dev-plan', 'ISTL-7')).toBe('ISTL-7')
    expect(phaseKey('dev-spec-sync', '')).toBe(null)
    expect(phaseKey('dev-exit', 'ISTL-7')).toBe(null)
    expect(phaseKey('playwright-cli', 'ISTL-7')).toBe(null)
  })

  test('a ticket artifact names its ticket, not the OS repo it sits in', () => {
    expect(artifactKey('/w/.claude/work/ISTL-7/plan.md')).toBe('ISTL-7')
    expect(artifactKey('/w/.claude/work/ISTL-7/attachments/INDEX.md')).toBe('ISTL-7')
    expect(artifactKey('/w/.claude/rules/tdd-bdd.md')).toBe(null)
    expect(artifactKey('/w/.worktrees/ISTL-7/src/app/a.ts')).toBe(null)
  })

  test('a typed command, raw or in its command-name form; never a mention', async () => {
    expect(typedPhaseKey('/dev-review ISTL-8')).toBe('ISTL-8')
    expect(typedPhaseKey('<command-name>/dev-push</command-name>\n<command-args>ISTL-8 --push</command-args>')).toBe('ISTL-8')
    expect(typedPhaseKey('продовжуй ISTL-8')).toBe(null)
    expect(typedPhaseKey('глянь /dev-review ISTL-8 пізніше')).toBe(null)
    expect(typedPhaseKey('/dev-plan ISTL-8')).toBe('ISTL-8')
    expect(typedPhaseKey('<command-name>/dev-research</command-name>\n<command-args>https://ispeedtolead.atlassian.net/browse/ISTL-8</command-args>')).toBe('ISTL-8')
  })
})

const file = (path: string, added = 1, removed = 0): DiffFile =>
  ({ path, status: 'M', added, removed, hunks: '', isBinary: false, isCut: false })

describe('layout', () => {
  test('groups by folder under the shared prefix, lockfiles apart', async () => {
    const lay = layoutFiles([
      file('src/app/b/x.ts'),
      file('package-lock.json', 0, 7),
      file('src/app/a/y.ts'),
      file('src/app/a/z.ts'),
    ])
    expect(lay.prefix).toBe('src/app/')
    expect(lay.groups.map(g => [g.dir, g.files.map(f => f.path)])).toEqual([
      ['a', ['src/app/a/y.ts', 'src/app/a/z.ts']],
      ['b', ['src/app/b/x.ts']],
    ])
    expect(lay.noise.map(f => f.path)).toEqual(['package-lock.json'])
    expect(lay.order.at(-1)).toBe('package-lock.json')
  })

  test('root files sit in their own group and keep the shared prefix', async () => {
    const lay = layoutFiles([file('package.json'), file('src/app/a/y.ts'), file('src/app/x.ts')])
    expect(lay.prefix).toBe('src/app/')
    expect(lay.groups.map(g => g.dir)).toEqual(['~root', '', 'a'])
  })

  test('commonDir is empty when paths share no folder', async () => {
    expect(commonDir(['a/x.ts', 'b/y.ts'])).toBe('')
    expect(commonDir(['a/b/x.ts'])).toBe('a/b/')
  })

  test('step wraps both ways; fit keeps the tail', async () => {
    expect(step(['a', 'b', 'c'], 'c', 1)).toBe('a')
    expect(step(['a', 'b', 'c'], 'a', -1)).toBe('c')
    expect(step([], 'a', 1)).toBe('')
    expect(fit('abcdef', 4)).toBe('…def')
  })
})

describe('bars', () => {
  test('sizeBar grows with the log of lines touched, split add/remove', async () => {
    expect(sizeBar(0, 0)).toEqual({ add: 0, del: 0, empty: 5 })
    expect(sizeBar(1, 0)).toEqual({ add: 1, del: 0, empty: 4 })
    expect(sizeBar(500, 500)).toEqual({ add: 3, del: 2, empty: 0 })
  })

  test('ratioBar keeps a cell for a non-zero side', async () => {
    expect(ratioBar(1, 999, 10)).toEqual({ add: 1, del: 9, empty: 0 })
    expect(ratioBar(999, 1, 10)).toEqual({ add: 9, del: 1, empty: 0 })
  })

  test('firstChangedLine skips the leading context', async () => {
    expect(firstChangedLine('@@ -10,7 +12,8 @@\n a\n b\n c\n+new')).toBe(15)
    expect(firstChangedLine('')).toBe(1)
  })
})

describe('ticket artifacts', () => {
  test('phase is the last token line; 🔒 while its done waits for a gate', async () => {
    expect(parsePhase('implement done: x\n')).toEqual({ token: 'implement', label: 'Реалізація', step: 5, isGate: true })
    expect(parsePhase('implement done: x\nimplement gate: approved y\nrun start: z')).toEqual({ token: 'implement', label: 'Реалізація', step: 5, isGate: false })
    // a loop-back from review re-opens implement and closes the review round
    expect(parsePhase('review done: a\nreview gate: approved b\nimplement done: c')).toEqual({ token: 'implement', label: 'Реалізація', step: 5, isGate: true })
    // ship: the gate comes before the done, so a done after it is not waiting
    expect(parsePhase('ship gate: approved a\nship done: b')).toEqual({ token: 'ship', label: 'Коміт і PR', step: 8, isGate: false })
    // notes never move the board; analyze moves it to Plan in flight, but never past a Plan already there
    expect(parsePhase('plan done: a\nanalyze done: b\nnote: verify done c')).toEqual({ token: 'plan', label: 'План', step: 3, isGate: true })
    expect(parsePhase('workspace done: a\nrun start: b\nanalyze done: c')).toEqual({ token: 'plan', label: 'План', step: 3, isGate: false })
    // a started step is the one in flight, until its own done reports (and may wait on a gate)
    expect(parsePhase('plan done: a\nplan gate: approved b\ncertify started: c')).toEqual({ token: 'certify', label: 'Специ', step: 4, isGate: false })
    expect(parsePhase('review done: a\nreview gate: approved b\nship started: c')).toEqual({ token: 'ship', label: 'Коміт і PR', step: 8, isGate: false })
    expect(parsePhase('certify started: a\ncertify done: b')).toEqual({ token: 'certify', label: 'Специ', step: 4, isGate: true })
    expect(parsePhase('merge done: a\nspec-sync done: b')).toEqual({ token: 'spec-sync', label: 'Синхронізовано', step: 12, isGate: false })
    // step 11: the session retro is gated like any board phase, and a loop-back voids its round
    expect(parsePhase('merge done: a\nretro done: b')).toEqual({ token: 'retro', label: 'Ретро', step: 11, isGate: true })
    expect(parsePhase('merge done: a\nretro done: b\nretro gate: approved c')?.isGate).toBe(false)
    expect(parsePhase('merge done: a\nretro skipped (x): b')?.isGate).toBe(false)
    expect(parsePhase('note: only prose')).toBe(null)
  })

  test('title, serve port and the PR by branch', async () => {
    expect(parseTitle('---\nticket: ISTL-5\n---\n# ISTL-5 — Fix the thing\n', 'ISTL-5')).toBe('Fix the thing')
    expect(parseTitle('# ISTL-5 — [Refactor&Optimization] Third-party CSS [FE] out\n', 'ISTL-5')).toBe('Third-party CSS out')
    expect(parsePort('ISTL-4=4203\nISTL-5=4209\n', 'ISTL-5')).toBe(4209)
    expect(parsePort('ISTL-55=4203\n', 'ISTL-5')).toBe(null)
    expect(parsePr('11 MERGED pass none unknown dev feature/x\n12 OPEN fail none conflict dev feature/ISTL-5\n', 'feature/ISTL-5'))
      .toEqual({ num: 12, state: 'open', ci: 'fail', review: 'none', mergeable: 'conflict' })
  })

  test('scope comes from Scope and Steps, never the context-only lines', async () => {
    const plan = [
      '## Plan: X', '### Scope', '- `src/app/a.service.ts` — change', '- Files to read for context: `src/app/ctx.ts`',
      '### Steps', '1. `b.component.ts` — wire it', '### Decisions', '- `src/app/decided.ts`', '## Brief', '### Index', '- `src/app/index.ts`',
    ].join('\n')
    expect(scopeTokens(plan, ['- 🟡 `src/app/fix.ts:12` — and footer.component.scss:9'])).toEqual(
      ['src/app/a.service.ts', 'b.component.ts', 'src/app/fix.ts', 'footer.component.scss'])
  })

  test('grouped spellings expand, folders keep their slash', async () => {
    const plan = [
      '### Scope',
      '- `shared/file-uploader/file-uploader.component.ts|.scss|.html` — encapsulation',
      '- `driver-js-styles.component.{ts,spec.ts}` — retired',
      '- NEW `ui/leaflet-styles/leaflet-styles.component.ts` + `.scss` (spec exists)',
      '- consumers: `pages/leads/lead-item-map-leaflet/`, `…/lead-item-map-modal/`',
    ].join('\n')
    expect(scopeTokens(plan, [])).toEqual([
      'shared/file-uploader/file-uploader.component.ts', 'shared/file-uploader/file-uploader.component.scss',
      'shared/file-uploader/file-uploader.component.html', 'driver-js-styles.component.ts', 'driver-js-styles.component.spec.ts',
      'ui/leaflet-styles/leaflet-styles.component.ts', 'ui/leaflet-styles/leaflet-styles.component.scss',
      'pages/leads/lead-item-map-leaflet/', 'lead-item-map-modal/',
    ])
  })

  test('folders and Angular units count as planned; a sibling of another kind does not', async () => {
    const tokens = ['lead-item-map-modal/', 'shared/components/chat/chat.module.ts', 'search-filters.component.ts']
    expect(isPlanned('src/app/x/lead-item-map-modal/m.component.html', tokens)).toBe(true)
    expect(isPlanned('src/app/shared/components/chat/chat.component.html', tokens)).toBe(true)
    expect(isPlanned('src/app/other/chat/chat.component.html', tokens)).toBe(false)
    // the store sits beside the component but is not the same unit
    expect(isPlanned('src/app/search-filters/store/search-filters.store.ts', tokens)).toBe(false)
  })

  test('a path is planned by full path, tail or bare name; a spec by its source', async () => {
    const tokens = ['src/app/a.service.ts', 'b.component.ts', 'core/c.ts']
    expect(isPlanned('src/app/a.service.ts', tokens)).toBe(true)
    expect(isPlanned('src/app/x/b.component.ts', tokens)).toBe(true)
    expect(isPlanned('src/app/core/c.ts', tokens)).toBe(true)
    expect(isPlanned('src/app/a.service.spec.ts', tokens)).toBe(true)
    expect(isPlanned('src/app/other/a.service.ts', tokens)).toBe(false)
    expect(isPlanned('src/app/d.ts', tokens)).toBe(false)
  })

  test('spec-tamper headings carry the verdict per path', async () => {
    const md = '# spec-tamper\n\n## 🔴 TAMPERED? `src/a.spec.ts` vs frozen RED — tests 3→2\n\n## 🟢 benign `src/b.spec.ts` vs frozen RED — tests only added (3→4)\n'
    const t = parseTamper(md)
    expect(t.get('src/a.spec.ts')).toEqual({ level: 'red', word: 'TAMPERED?', note: 'tests 3→2' })
    expect(t.get('src/b.spec.ts')?.level).toBe('ok')
  })

  test('flags: a touched RED spec first, then files outside the plan; lockfiles never', async () => {
    const ticket: TicketInfo = {
      key: 'ISTL-5', title: '', phase: null, port: null, pr: null, gh: '', jira: '', gate: [], findings: [], findingsFrom: '', serve: null, git: null, conflicts: ['src/a.ts'], devFetchedAt: null, acs: [], acSource: '', acExtras: [],
      scope: ['src/a.ts'],
      specs: [
        { path: 'src/a.spec.ts', level: 'red', word: 'TAMPERED?', note: 'tests 3→2' },
        { path: 'src/z.spec.ts', level: 'ok', word: 'benign', note: '' },
      ],
    }
    const flags = flagFiles([file('src/a.ts'), file('src/a.spec.ts'), file('src/z.spec.ts'), file('src/drift.ts'), file('package-lock.json')], ticket)
    expect([...flags].map(([p, f]) => [p, f.kind])).toEqual([
      ['src/a.ts', 'conflict'],
      ['src/a.spec.ts', 'red'],
      ['src/z.spec.ts', 'outside'],
      ['src/drift.ts', 'outside'],
    ])
    expect(flagFiles([file('src/drift.ts')], null).size).toBe(0)
  })
})

test('a ticket worktree shows its phase, links and the scope check', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-5'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-5/ticket.md': '# ISTL-5 — Fix the thing\n',
    '/w/.claude/work/ISTL-5/state.md': 'certify done: a\ncertify gate: approved b\nimplement done: c\n',
    '/w/.claude/work/ISTL-5/plan.md': '### Scope\n- `src/a.ts` — the change\n### Decisions\n',
    '/w/.worktrees/.ports': 'ISTL-5=4209\n',
    '/run/istl-cache/pr-status': '12 OPEN pass none conflict dev feature/ISTL-5\n',
    '/run/istl-cache/gh-repo': 'https://github.com/o/r\n',
  }
  on('env.get', async (_$, e) => ({ value: (e as { name: string }).name === 'XDG_RUNTIME_DIR' ? '/run' : '/home/me' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    const args = e.argv.slice(3).join(' ')
    const out =
      args === 'rev-parse --show-toplevel' ? `${repo}\n`
      : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/ISTL-5\n'
      : args.startsWith('diff HEAD') ? RAW
      : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /Fix the thing/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /Реалізація\s+5\/11\s+🔒 чекає на тебе/ })).toBeTruthy()
  expect(await ui.find({ type: 'Link', href: 'http://localhost:4209' } as never)).toBeTruthy()
  expect(await ui.find({ type: 'Link', href: 'https://github.com/o/r/pull/12' } as never)).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 поза планом/ })).toBeTruthy()
  // «Підсумок» names the rows and the file outside the plan
  expect(await ui.find({ type: 'Text', text: 'Підсумок' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /^План\s*$/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: ': gone.ts' })).toBeTruthy()
  // gone.ts is not in the plan: f narrows the list to it
  await ui.press({ key: 'flagged' })
  expect(await ui.find({ type: 'Text', text: /показано 1 позначених з 2/ })).toBeTruthy()
  await ui.press({ key: 'f:gone.ts' })
  expect(await ui.find({ type: 'Text', text: /не названий у plan.md/ })).toBeTruthy()
})

test('a hot reload over a snapshot an older version kept draws instead of throwing', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-6'
  let opened = 0
  on('ui.open', async () => { opened++; return { value: { isPlaced: true } } as never })
  on('command.register', async () => ({ value: undefined }) as never)
  on('session.start', async () => ({ cwd: '/w' }) as never)
  answerGit(on, cwd => (cwd.startsWith(repo) ? repo : null))
  // What the pre-ticket module left in the session: a repo, a snapshot with no
  // ticket and no base, and no isOpen key at all.
  let isReloaded = false
  on('state.get', async ($$, e, next) => {
    const key = (e as unknown as { key: string }).key
    if (key === 'repo') return { value: { value: repo, version: 1 } } as never
    if (key === 'snapshot' && !isReloaded) return { value: { value: { repo, branch: 'feature/x', files: [], error: '', at: 0 }, version: 1 } } as never
    return next(e)
  })

  expect(await paneShows($, /ISTL-6/ as never)).toBe(true)
  isReloaded = true
  await $.session.start({ cwd: '/w' } as never)
  expect(opened).toBe(1)
})

const REVIEW = [
  '## round 1 — a · panel · 1 blocking / 1 non-blocking',
  '### 🔴 Blocking (must fix)',
  '- `src/old.ts:1` — fixed long ago',
  '',
  '## round 2 — b · panel · 1 blocking / 2 non-blocking (unrefuted) · bundle FRESH',
  '### 🔴 Blocking (must fix — confirmed)',
  '- `src/a.ts:63` — The dialog never closes → fix it',
  '### 🟡 Non-blocking (should fix)',
  '- `src/a.ts:86` — Observer in the zone',
  '- `src/b.scss:13` — raw tag selector',
  '### Dimensions clean',
  '- security',
].join('\n')

const FIX = [
  '## round 1 — from verify · a',
  '- FAILED · row 4 · `src/pill.scss:39` — pill stays on screen',
  'closed: implement done b',
  '',
  '## round 2 — from review · c',
  '- 🟡 correctness · `src/a.ts:86` — Observer in the zone',
  '- 🔴 a11y · `src/b.scss` — no focus ring',
  '- 🟡 spec-delta · scenarios.md wording (no file)',
  '  done-by-main-loop: x',
].join('\n')

const VERIFY = [
  '## round 1 · tree a', '### Verdict: FAIL (row 4)', '',
  '## round 2 · tree b', '### e2e suite', '- search-filters: 19 passed / 2 failed (handed over)',
  '### Acceptance criteria', '- [x] 1 Jiggle — PASS', '- [x] 2 Smoke — PASS', '- [ ] 3 Focus ring — FAIL', '  - [x] sub-clause',
  '### Verdict: FAIL (row 3)',
].join('\n')

describe('gate line and findings', () => {
  test('review: the last round only, levels from the heading above', async () => {
    const r = parseReview(REVIEW)
    expect([r?.n, r?.blocking, r?.other]).toEqual([2, 1, 2])
    expect(r?.findings).toEqual([
      { path: 'src/a.ts', line: 63, level: 'red', text: 'The dialog never closes → fix it' },
      { path: 'src/a.ts', line: 86, level: 'amber', text: 'Observer in the zone' },
      { path: 'src/b.scss', line: 13, level: 'amber', text: 'raw tag selector' },
    ])
  })

  test('fix list: the last round is open until its closed: line; items without a file still count', async () => {
    const f = parseFixRound(FIX)
    expect([f?.n, f?.from, f?.isOpen, f?.count]).toEqual([2, 'review', true, 3])
    expect(f?.findings.map(x => [x.path, x.line, x.level])).toEqual([['src/a.ts', 86, 'amber'], ['src/b.scss', null, 'red']])
    expect(parseFixRound(FIX + '\nclosed: implement done d')?.isOpen).toBe(false)
  })

  test('verify: verdict, top-level criteria and the e2e tally of the last round', async () => {
    expect(parseVerify(VERIFY)).toEqual({ n: 2, verdict: 'FAIL', ticked: 2, rows: 3, e2e: { passed: 19, failed: 2 } })
    expect(parseVerify('## round 1 · tree a\n### Acceptance criteria\n- [x] 1 ok')?.verdict).toBe(null)
  })

  test('plan: unchecked open questions block implementation', async () => {
    const plan = '### Open questions (block implementation until answered)\n- [ ] a?\n- [x] b\n\n## Brief\n- [ ] not a question'
    expect(parseOpenQuestions(plan)).toEqual({ open: 1, total: 2 })
  })

  test('each phase shows its own gate; an open fix round is what Implement owes', async () => {
    const docs = { plan: '', fix: FIX, verify: VERIFY, review: REVIEW }
    const at = (token: string) => gateOf({ token, label: '', step: 0, isGate: true }, docs)
    expect(at('implement').gate.map(p => p.text)).toEqual(['раунд виправлень 2', 'з review', '3 пункти до виправлення'])
    expect(at('implement').findingsFrom).toBe('раунд виправлень 2')
    // closed at the implement gate: still the items the diff should answer
    const done = gateOf({ token: 'implement', label: '', step: 0, isGate: true }, { ...docs, fix: FIX + '\nclosed: x' })
    expect(done.gate.map(p => p.text)).toEqual(['раунд виправлень 2', 'з review', '3 пункти виправлено'])
    expect([done.findingsFrom, done.findings.length]).toEqual(['раунд виправлень 2, виправлено', 2])
    expect(at('verify').gate.map(p => [p.text, p.level])).toEqual([
      ['перевірка, раунд 2', 'dim'], ['FAIL', 'red'], ['2 з 3 критеріїв', 'amber'], ['e2e 19/21', 'amber'],
    ])
    // review shows its own findings once no fix round is open
    const closed = gateOf({ token: 'review', label: '', step: 0, isGate: true }, { ...docs, fix: FIX + '\nclosed: x' })
    expect(closed.gate.map(p => p.text)).toEqual(["рев'ю, раунд 2", '1 блокуючий', '2 неблокуючі'])
    expect([closed.findingsFrom, closed.findings.length]).toEqual(["рев'ю, раунд 2", 3])
    expect(at('ship').gate).toEqual([])
    expect(gateOf(null, docs).findings).toEqual([])
  })
})

test('findings mark their files and open the IDE at their line', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-8'
  let launched: readonly string[] = []
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-8/state.md': 'review done: a\n',
    '/w/.claude/work/ISTL-8/review.md': '## round 1 — a · panel · 1 blocking / 0 non-blocking\n### 🔴 Blocking\n- `src/a.ts:42` — breaks the thing\n- `src/zzz.ts:1` — not in the diff\n',
  }
  on('env.get', async () => ({ value: '/home/me' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    if (e.argv[0] === 'webstorm') launched = e.argv
    const args = e.argv.slice(3).join(' ')
    const out =
      args === 'rev-parse --show-toplevel' ? `${repo}\n`
      : args === 'rev-parse --abbrev-ref HEAD' ? 'feature/ISTL-8\n'
      : args.startsWith('diff HEAD') ? RAW
      : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /рев'ю, раунд 1/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 у файлах поза диффом/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /●1/ })).toBeTruthy()
  await ui.press({ key: 'f:src/a.ts' })
  expect(await ui.find({ type: 'Text', text: 'breaks the thing' })).toBeTruthy()
  await ui.press({ key: 'fl:0' })
  expect(launched).toEqual(['webstorm', '--line', '42', `${repo}/src/a.ts`])
})

describe('git, serve and dev', () => {
  test('serve state from the status line probes', async () => {
    const probes = 'BE up 🟢\nSV ISTL-1 🟢\nSV ISTL-2 🟠\nSV ISTL-3 🟤\n'
    expect(['ISTL-1', 'ISTL-2', 'ISTL-3', 'ISTL-4'].map(k => parseServe(probes, k))).toEqual(['up', 'boot', 'down', null])
  })

  test('merge-tree: clean, conflicted, or no answer', async () => {
    expect(parseConflicts('abc123\nexit:0\n')).toEqual([])
    expect(parseConflicts('abc123\npackage.json\nsrc/index.html\nexit:1\n')).toEqual(['package.json', 'src/index.html'])
    expect(parseConflicts('fatal: no origin/dev\n')).toBe(null)
    expect(parseConflicts('exit:128\n')).toBe(null)
  })

  test('ages read short', async () => {
    expect([ago(90_000), ago(5 * 3_600_000), ago(3 * 86_400_000), ago(-5)]).toEqual(['1 хв', '5 год', '3 дн', '0 хв'])
  })
})

test('near the merge: conflicts with dev, unpushed commits and the serve show', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-9'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-9/state.md': 'review done: a\nreview gate: approved b\nship gate: approved c\n',
    '/run/istl-cache/probes': 'SV ISTL-9 🟤\n',
    '/w/.worktrees/.ports': 'ISTL-9=4210\n',
  }
  let probed = 0
  on('env.get', async (_$, e) => ({ value: (e as { name: string }).name === 'XDG_RUNTIME_DIR' ? '/run' : '/home/me' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    const ok = (stdout: string, exitCode = 0) => ({ value: { exitCode, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
    if (e.argv[0] === 'sh') { probed++; return ok('tree1\ngone.ts\npackage.json\nexit:1\n') }
    const args = e.argv.slice(3).join(' ')
    if (args === 'rev-parse --show-toplevel') return ok(`${repo}\n`)
    if (args === 'rev-parse --abbrev-ref HEAD') return ok('feature/ISTL-9\n')
    if (args === 'rev-list --left-right --count origin/main...HEAD') return ok('21\t3\n')
    if (args === 'rev-list --count refs/remotes/origin/feature/ISTL-9..HEAD') return ok('2\n')
    if (args.startsWith('diff HEAD')) return ok(RAW)
    return ok('')
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(probed).toBeGreaterThan(0)
  expect(await ui.find({ type: 'Text', text: /2 файли конфліктують з dev/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /\+1 поза диффом/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '2 не запушено' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /main \+21/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /localhost:4210 зупинено/ })).toBeTruthy()
  // gone.ts is in the diff and conflicts: it is flagged first
  await ui.press({ key: 'f:gone.ts' })
  expect(await ui.find({ type: 'Text', text: /конфлікт з origin\/dev/ })).toBeTruthy()
})

test('far from the merge the dev check does not run', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-10'
  let probed = 0
  on('fs.read', async (_$, e) => {
    if (e.path.endsWith('ISTL-10/state.md')) return { value: 'implement done: a\n' } as never
    throw new Error('ENOENT')
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('process.run', async (_$, e) => {
    if (e.argv[0] === 'sh') probed++
    const args = e.argv.slice(3).join(' ')
    const out = args === 'rev-parse --show-toplevel' ? `${repo}\n` : args.startsWith('diff HEAD') ? RAW : ''
    return { value: { exitCode: 0, stdout: out, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)
  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  expect(probed).toBe(0)
})

test('criteria in the ticket order as a tree: the headline test in sight, ours and the person\'s under their criterion', async ($, on) => {
  const time = mock.clock(on)
  const repo = '/w/.worktrees/ISTL-8'
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-8/ticket.md': '# ISTL-8 — Assets\n### Acceptance criteria\n1. Folder shrinks.\n\n2. No 404 on key pages.\n\n3. CloudFront has no 404 after a week.\n\n7. AI asset is at most 200 KB.\n',
    '/w/.claude/work/ISTL-8/state.md': 'verify done: a\n',
    '/w/.claude/work/ISTL-8/plan.md': '### Scope\n- `src/a.ts` — the change\n- AC1 «Папка схудла» → this round: commit 1\n- AC2 → this round: smoke\n- AC3 → post-release: logs only after a week\n- AC7 → later: step 4 owns sphere.gif\n### Decisions\n',
    '/w/.claude/work/ISTL-8/scenarios.md': [
      '## Spec map',
      '| Requirement · Scenario | AC | Route | Target | Assert via |',
      '|---|---|---|---|---|',
      '| Assets · Folder size after cleanup | AC1* — ≤ 12 MB, our number | ★ check | `du -sb src/assets/img` | x |',
      '| Smoke · Smoke pages request no missing image asset | AC2 | ★ verify·e2e | new UI-ASSETS-SMOKE | x |',
      '| Assets · Keep-list entries are never reported | AC1 · own — risk: logo.png is the push icon | unit | `keep.spec.ts` | x |',
      '| Phone · Phone image stays small | AC2 · user — answered at the plan gate | verify·e2e | UI-ASSETS-PHONE-01 | x |',
      '| Pro · Pro plan renders unchanged | own — regression of the pro-plan page | verify·e2e | UI-PRO-01 | x |',
    ].join('\n'),
    '/w/.claude/work/ISTL-8/verify.md': '## round 1 · t\n### Acceptance criteria\n- [x] Folder size after cleanup — PASS\n- [x] Smoke pages request no missing image asset — PASS\n- [x] Keep-list entries are never reported — PASS\n- [ ] Phone image stays small — FAILED: 180 KB\n- [x] Pro plan renders unchanged — PASS\n### Verdict: FAIL\n',
  }
  on('env.get', async (_$, e) => ({ value: (e as { name: string }).name === 'XDG_RUNTIME_DIR' ? '/run' : '/home/me' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  answerGit(on, cwd => (cwd.startsWith(repo) ? repo : null))
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: `${repo}/src/a.ts`, old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 120, placement: 'dock' } as never })
  // the head: this round's criteria, the tests behind them by kind, what waits, what stands apart
  expect(await ui.find({ type: 'Text', text: /2 відкладено/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: / з 2 виконано/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /перевірок 4 з 5/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 поза AC/ })).toBeTruthy()
  expect(await ui.find({ type: 'Button', text: /З тікета/ })).toBeFalsy()
  // one list in the ticket's order: the plan's title over the ticket's words, a deferred one in its place
  const labels = (await ui.findAll({ type: 'Button' })).map(b => b.key ?? '').filter(k => /^acb:/.test(k))
  expect(labels).toEqual(['acb:1', 'acb:2', 'acb:3', 'acb:7'])
  expect(await ui.find({ type: 'Button', key: 'acb:1', text: /^Папка схудла/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /після релізу/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /крок 4/ })).toBeTruthy()
  // the headline test is in sight folded; a failed sub-criterion of the person's too, with verify's words
  expect(await ui.find({ type: 'Text', text: /new UI-ASSETS-SMOKE/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /UI-ASSETS-PHONE-01/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /180 KB/ })).toBeTruthy()
  // a passing one adds up to a line until the criterion opens
  expect(await ui.find({ type: 'Text', text: /ще 1 перевірка — unit 1 ✓/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /^keep$/ })).toBeFalsy()
  await ui.press({ key: 'acb:1' })
  expect(await ui.find({ type: 'Text', text: /^keep$/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /risk: logo.png is the push icon/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /наше прочитання: ≤ 12 MB, our number/ })).toBeTruthy()
  // opened: the ticket's words and the plan under labels, the proofs grouped, the kind on the right
  expect(await ui.find({ type: 'Text', text: /^Тікет просить/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /^Ми робимо/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: 'Головний тест' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /^команда\s+$/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /^du -sb src\/assets\/img$/ })).toBeTruthy()
  // one criterion open at a time
  await ui.press({ key: 'acb:2' })
  expect(await ui.find({ type: 'Text', text: /^keep$/ })).toBeFalsy()
  await ui.press({ key: 'acb:2' })
  // no gap is raised for what the plan put off
  expect(await ui.find({ type: 'Text', text: /питання до плану/ })).toBeFalsy()
  // a row naming no criterion stands apart, and folds
  expect(await ui.find({ type: 'Text', text: /не стоять під критерієм цього раунду/ })).toBeTruthy()
  await ui.press({ key: 'axb:own:Pro plan renders unchanged' })
  expect(await ui.find({ type: 'Text', text: /Тікет цього не просить/ })).toBeTruthy()
  await ui.press({ key: 'acgb:extra' })
  expect(await ui.find({ type: 'Button', key: 'axb:own:Pro plan renders unchanged' } as never)).toBeFalsy()
})

test('research before a worktree shows the ticket card, and the diff joins once Workspace makes it', async ($, on) => {
  const time = mock.clock(on)
  let hasTree = false
  const files: Record<string, string> = {
    '/w/.claude/work/ISTL-11/ticket.md': '# ISTL-11 — Lead filters return false empty\n',
    '/w/.claude/work/ISTL-11/state.md': 'research done: a\n',
  }
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('env.get', async () => ({ value: '/run' }) as never)
  on('fs.read', async (_$, e) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  answerGit(on, cwd => (hasTree && cwd.startsWith('/w/.worktrees/ISTL-11') ? '/w/.worktrees/ISTL-11' : null))
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.prompt.submit({ text: '/dev-research ISTL-11' } as never)
  const ui = await $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /Lead filters return false empty/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /worktree ще нема/ })).toBeTruthy()
  expect(await ui.find({ type: 'Link', href: 'https://ispeedtolead.atlassian.net/browse/ISTL-11' } as never)).toBeTruthy()

  hasTree = true
  await $.tool.call({ tool: 'Skill', skill: 'dev-workspace', args: 'ISTL-11' } as never)
  await time.advance(400)
  expect(await ui.find({ type: 'Text', text: /2 файли/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /worktree ще нема/ })).toBeFalsy()
})

test('the tab is named by the ticket KEY, or by the repo outside a ticket', async ($, on) => {
  const time = mock.clock(on)
  const titles: string[] = []
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async (_$, e) => { titles.push(String((e as { title?: string }).title)); return { value: { isPlaced: true } } as never })
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/ISTL-12') ? '/w/.worktrees/ISTL-12' : cwd.startsWith('/w') ? '/w' : null))
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: '/w/CLAUDE.md', old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  await $.tool.call({ tool: 'Edit', file_path: '/w/.worktrees/ISTL-12/src/a.ts', old_string: 'a', new_string: 'b' } as never)
  await time.advance(400)
  expect(titles).toEqual(['w', 'ISTL-12'])
})

describe('the formats real tickets write', () => {
  test('a quoted path keeps its whole extension and its line', async () => {
    const r = parseReview('## round 1 — a · 0 blocking / 1 non-blocking\n### 🟡 Non-blocking\n- 🟡 dim · `src/x/a.component.ts:111` — text')
    expect(r?.findings).toEqual([{ path: 'src/x/a.component.ts', line: 111, level: 'amber', text: 'text' }])
  })

  test('review: dot-led bullets and numbered paragraphs, bare path:line, a head without the tally', async () => {
    const bullets = parseReview([
      '## round 1 — a · panel',
      '### Non-blocking (should fix)',
      '- 🟡 istl-select.component.spec.ts:376 — fake typed as any',
      '- 🟣 filters.component.scss:12 — pre-existing',
    ].join('\n'))
    expect(bullets?.findings).toEqual([
      { path: 'istl-select.component.spec.ts', line: 376, level: 'amber', text: 'fake typed as any' },
      { path: 'filters.component.scss', line: 12, level: 'dim', text: 'pre-existing' },
    ])
    const paragraphs = parseReview([
      '## round 1 — a · single reviewer',
      'Blocking: none.',
      '',
      '🔴 1. Dropdown paints over the bar — search-filters.component.scss:54-58 (removed `__x`). Fix: `a { b }` — never on the card.',
      '🟡 filters.component.scss:125-127 stale comment (frozen RED spec — note only)',
      '',
      'Verified OK: spec.md:1455, lint CLEAN',
      '### Dimensions clean',
      '- a.component.ts:1 — fine',
    ].join('\n'))
    expect(paragraphs?.findings).toEqual([
      { path: 'search-filters.component.scss', line: 54, level: 'red', text: 'Dropdown paints over the bar' },
      { path: 'filters.component.scss', line: 125, level: 'amber', text: 'stale comment (frozen RED spec — note only)' },
    ])
    expect([paragraphs?.blocking, paragraphs?.other]).toEqual([1, 1])
    // the heading's words give the level when the item has no dot
    expect(parseReview('## round 1\n### Blocking\n- a.ts:3 — x\n### Pre-existing\n- b.ts:4 — y')?.findings.map(f => f.level)).toEqual(['red', 'dim'])
  })

  test('fix list: an item without backticks still marks its file', async () => {
    const f = parseFixRound([
      '## round 1 — from review · a',
      '- 🟠 src/app/x/search-filters.component.scss (card block, where `__pinned` used to be) — an open list paints over the bar',
      '- 🔴 src/app/lead-hub/lead-hub.component.ts:30 and :85 — leaked provider',
    ].join('\n'))
    expect(f?.findings).toEqual([
      { path: 'src/app/x/search-filters.component.scss', line: null, level: 'amber', text: 'an open list paints over the bar' },
      { path: 'src/app/lead-hub/lead-hub.component.ts', line: 30, level: 'red', text: 'leaked provider' },
    ])
  })

  test('verify: a round-tagged verdict and PARTIAL-PASS, amber on the gate', async () => {
    expect(parseVerify('## round 2 · x\n### Verdict (round 2): PASS for row 6\n')?.verdict).toBe('PASS')
    const partial = '## round 1 · x\n### Verdict: PARTIAL-PASS — 7/8\n'
    expect(parseVerify(partial)?.verdict).toBe('PARTIAL-PASS')
    const g = gateOf({ token: 'verify', label: '', step: 0, isGate: true }, { plan: '', fix: '', verify: partial, review: '' })
    expect(g.gate[1]).toEqual({ text: 'PARTIAL-PASS', level: 'amber' })
  })

  test("research's gate is conditional: its done is never 🔒, as on the status line", async () => {
    expect(parsePhase('research done: a\n')).toEqual({ token: 'research', label: 'Дослідження', step: 1, isGate: false })
  })

  test('spec-sync done is a token line: a later one moves the board past it', async () => {
    expect(parsePhase('merge done: a\nspec-sync done: b\nimplement started: c')).toEqual({ token: 'implement', label: 'Реалізація', step: 5, isGate: false })
    expect(parsePhase('merge done: a\nspec-sync done: b\nrun start: c\nnote: x')?.token).toBe('spec-sync')
  })

  test('scope: what the plan keeps out or untouched cuts into a planned folder', async () => {
    const plan = [
      '### Scope',
      '- Files to modify:',
      '  - `src/assets/img/**` (deletions only) · `src/assets/js/ckeditor5/ckeditor.js.map` deleted',
      '  - `/home/u/ws/.worktrees/ISTL-1/src/app/a.service.ts` · `/src/app/b.ts`',
      '- Out of scope (the implement gate judges drift against this line):',
      '  - The deferred set, kept untouched: `src/assets/img/christmas/**`, `icons/android-chrome-512x512.png`',
      '  - The asset COPY of `src/assets/js/ckeditor5/`',
      '- `c.component.ts` — back in scope',
      '### Steps',
      '1. Keep-list (array in the script): `icons/` (PWA), `logo.png`',
    ].join('\n')
    const tokens = scopeTokens(plan, [])
    expect(tokens).toContain('src/app/a.service.ts')
    expect(tokens).toContain('src/app/b.ts')
    expect(tokens).toContain('c.component.ts')
    expect(isPlanned('src/assets/img/old-banner.png', tokens)).toBe(true)
    expect(isPlanned('src/assets/js/ckeditor5/ckeditor.js.map', tokens)).toBe(true)
    expect(isPlanned('src/assets/img/christmas/5.jpg', tokens)).toBe(false)
    expect(isPlanned('src/assets/img/icons/android-chrome-512x512.png', tokens)).toBe(false)
    expect(isPlanned('src/assets/icons/foo.svg', tokens)).toBe(false)
    expect(isPlanned('src/assets/img/logo.png', tokens)).toBe(false)
    expect(isPlanned('src/app/c.component.html', tokens)).toBe(true)
  })
})
