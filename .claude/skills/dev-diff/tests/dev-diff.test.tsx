import { describe, expect, mock, test } from 'claude-code/testing'

import { ago, fitHunks, flagFiles, parseDiff, phaseKey, rootOf, typedPhaseKey } from '../hooks/register'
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
    mock.clock(on)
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

    const ui = await $.ui.mount({ plugin: 'dev-diff', surface, component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } as never })
    expect(await ui.find({ type: 'Text', text: /2 files/ })).toBeTruthy()
    // two small files: every diff is inline under the list
    expect(await ui.find({ type: 'Code', text: /\+new/ })).toBeTruthy()
    // a row opens the file view (root files list first); next wraps around
    await ui.press({ key: 'f:src/a.ts' })
    expect(await ui.find({ type: 'Text', text: '2 of 2' })).toBeTruthy()
    expect(await ui.find({ type: 'Code', text: /\+new/ })).toBeTruthy()
    await ui.press({ key: 'next' })
    expect(await ui.find({ type: 'Text', text: '1 of 2' })).toBeTruthy()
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
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } })
  return (await ui.find({ type: 'Text', text })) !== undefined
}

test('a typed /dev-<phase> KEY switches the pane to that worktree', async ($, on) => {
  mock.clock(on)
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/') ? cwd : null))

  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-implement ISTL-7' } as never)
  expect(await paneShows($, 'ISTL-7')).toBe(true)
})

test('a session standing inside a worktree still finds the ticket and its worktree', async ($, on) => {
  mock.clock(on)
  on('session.cwd', async () => ({ value: '/w/.worktrees/ISTL-7' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  answerGit(on, cwd => (cwd === '/w/.worktrees/ISTL-7' ? cwd : null))

  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-specs ISTL-7' } as never)
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /no worktree yet/ })).toBeFalsy()
  expect(await ui.find({ type: 'Text', text: /2 files/ })).toBeTruthy()
})

test('the workspace root is cut from a cwd below it', () => {
  expect(rootOf('/w/.worktrees/ISTL-7')).toBe('/w')
  expect(rootOf('/w/.worktrees/ISTL-7/src/app')).toBe('/w')
  expect(rootOf('/w/.claude/scripts')).toBe('/w')
  expect(rootOf('/w')).toBe('/w')
})

test('a new session opens nothing until a /dev-* command names a ticket', async ($, on) => {
  mock.clock(on)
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
  mock.clock(on)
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
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 80, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: 'whole branch' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /2 files/ })).toBeTruthy()
})

test('a worktree that is gone closes the pane', async ($, on) => {
  mock.clock(on)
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
  isGone = true
  const out = await $.command.run({ command: 'dev-diff', args: '' } as never)
  expect((out as { text: string }).text).toBe('That worktree is gone.')
  expect(closed).toBe(1)
  expect(await paneShows($, /Nothing to diff yet/ as never)).toBe(true)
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
    expect(parsePhase('implement done: x\n')).toEqual({ token: 'implement', label: 'Implement', step: 5, isGate: true })
    expect(parsePhase('implement done: x\nimplement gate: approved y\nrun start: z')).toEqual({ token: 'implement', label: 'Implement', step: 5, isGate: false })
    // a loop-back from review re-opens implement and closes the review round
    expect(parsePhase('review done: a\nreview gate: approved b\nimplement done: c')).toEqual({ token: 'implement', label: 'Implement', step: 5, isGate: true })
    // ship: the gate comes before the done, so a done after it is not waiting
    expect(parsePhase('ship gate: approved a\nship done: b')).toEqual({ token: 'ship', label: 'Commit & PR', step: 8, isGate: false })
    // notes never move the board; analyze moves it to Plan in flight, but never past a Plan already there
    expect(parsePhase('plan done: a\nanalyze done: b\nnote: verify done c')).toEqual({ token: 'plan', label: 'Plan', step: 3, isGate: true })
    expect(parsePhase('workspace done: a\nrun start: b\nanalyze done: c')).toEqual({ token: 'plan', label: 'Plan', step: 3, isGate: false })
    // a started step is the one in flight, until its own done reports (and may wait on a gate)
    expect(parsePhase('plan done: a\nplan gate: approved b\ncertify started: c')).toEqual({ token: 'certify', label: 'Specs', step: 4, isGate: false })
    expect(parsePhase('review done: a\nreview gate: approved b\nship started: c')).toEqual({ token: 'ship', label: 'Commit & PR', step: 8, isGate: false })
    expect(parsePhase('certify started: a\ncertify done: b')).toEqual({ token: 'certify', label: 'Specs', step: 4, isGate: true })
    expect(parsePhase('merge done: a\nspec-sync done: b')).toEqual({ token: 'spec-sync', label: 'Synced', step: 11, isGate: false })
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
      key: 'ISTL-5', title: '', phase: null, port: null, pr: null, gh: '', jira: '', gate: [], findings: [], findingsFrom: '', serve: null, git: null, conflicts: ['src/a.ts'], devFetchedAt: null,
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
  mock.clock(on)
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
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /Fix the thing/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /Implement\s+5\/10\s+🔒 waits on you/ })).toBeTruthy()
  expect(await ui.find({ type: 'Link', href: 'http://localhost:4209' } as never)).toBeTruthy()
  expect(await ui.find({ type: 'Link', href: 'https://github.com/o/r/pull/12' } as never)).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 outside the plan/ })).toBeTruthy()
  // gone.ts is not in the plan: f narrows the list to it
  await ui.press({ key: 'flagged' })
  expect(await ui.find({ type: 'Text', text: /showing 1 flagged of 2/ })).toBeTruthy()
  await ui.press({ key: 'f:gone.ts' })
  expect(await ui.find({ type: 'Text', text: /not named in plan.md/ })).toBeTruthy()
})

test('a hot reload over a snapshot an older version kept draws instead of throwing', async ($, on) => {
  mock.clock(on)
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
    expect(at('implement').gate.map(p => p.text)).toEqual(['fix round 2', 'from review', '3 items to do'])
    expect(at('implement').findingsFrom).toBe('fix round 2')
    // closed at the implement gate: still the items the diff should answer
    const done = gateOf({ token: 'implement', label: '', step: 0, isGate: true }, { ...docs, fix: FIX + '\nclosed: x' })
    expect(done.gate.map(p => p.text)).toEqual(['fix round 2', 'from review', '3 items done'])
    expect([done.findingsFrom, done.findings.length]).toEqual(['fix round 2 (done)', 2])
    expect(at('verify').gate.map(p => [p.text, p.level])).toEqual([
      ['verify round 2', 'dim'], ['FAIL', 'red'], ['2/3 criteria', 'amber'], ['e2e 19/21', 'amber'],
    ])
    // review shows its own findings once no fix round is open
    const closed = gateOf({ token: 'review', label: '', step: 0, isGate: true }, { ...docs, fix: FIX + '\nclosed: x' })
    expect(closed.gate.map(p => p.text)).toEqual(['review round 2', '1 blocking', '2 non-blocking'])
    expect([closed.findingsFrom, closed.findings.length]).toEqual(['review round 2', 3])
    expect(at('ship').gate).toEqual([])
    expect(gateOf(null, docs).findings).toEqual([])
  })
})

test('findings mark their files and open the IDE at their line', async ($, on) => {
  mock.clock(on)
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
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /review round 1/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 on files outside the diff/ })).toBeTruthy()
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
    expect([ago(90_000), ago(5 * 3_600_000), ago(3 * 86_400_000), ago(-5)]).toEqual(['1m', '5h', '3d', '0m'])
  })
})

test('near the merge: conflicts with dev, unpushed commits and the serve show', async ($, on) => {
  mock.clock(on)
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
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(probed).toBeGreaterThan(0)
  expect(await ui.find({ type: 'Text', text: /2 files conflict with dev/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /\+1 outside the diff/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '2 unpushed' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /main \+21/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /localhost:4210 stopped/ })).toBeTruthy()
  // gone.ts is in the diff and conflicts: it is flagged first
  await ui.press({ key: 'f:gone.ts' })
  expect(await ui.find({ type: 'Text', text: /conflicts with origin\/dev/ })).toBeTruthy()
})

test('far from the merge the dev check does not run', async ($, on) => {
  mock.clock(on)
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
  expect(probed).toBe(0)
})

test('research before a worktree shows the ticket card, and the diff joins once Workspace makes it', async ($, on) => {
  mock.clock(on)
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
  const ui = await $.ui.mount({ plugin: 'dev-diff', surface: 'terminal', component: 'Pane', requestId: 'dev-diff', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } as never })
  expect(await ui.find({ type: 'Text', text: /Lead filters return false empty/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /no worktree yet/ })).toBeTruthy()
  expect(await ui.find({ type: 'Link', href: 'https://ispeedtolead.atlassian.net/browse/ISTL-11' } as never)).toBeTruthy()

  hasTree = true
  await $.tool.call({ tool: 'Skill', skill: 'dev-workspace', args: 'ISTL-11' } as never)
  expect(await ui.find({ type: 'Text', text: /2 files/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /no worktree yet/ })).toBeFalsy()
})

test('the tab is named by the ticket KEY, or by the repo outside a ticket', async ($, on) => {
  mock.clock(on)
  const titles: string[] = []
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('ui.open', async (_$, e) => { titles.push(String((e as { title?: string }).title)); return { value: { isPlaced: true } } as never })
  answerGit(on, cwd => (cwd.startsWith('/w/.worktrees/ISTL-12') ? '/w/.worktrees/ISTL-12' : cwd.startsWith('/w') ? '/w' : null))
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)

  await $.tool.call({ tool: 'Edit', file_path: '/w/CLAUDE.md', old_string: 'a', new_string: 'b' } as never)
  await $.tool.call({ tool: 'Edit', file_path: '/w/.worktrees/ISTL-12/src/a.ts', old_string: 'a', new_string: 'b' } as never)
  expect(titles).toEqual(['w', 'ISTL-12'])
})
