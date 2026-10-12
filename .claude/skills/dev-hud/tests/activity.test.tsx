import { describe, expect, mock, test } from 'claude-code/testing'

import { bounce, checkStage, clock, doneBar, estimate, expandVars, isAbandoned, isRealRun, parsePlaywright, parseTaskNotification, parseVitest, quietLevel, runsOfCommand, since, taskOutputOf, verdictOf, visibleRuns } from '../hooks/activity'
import { checkSummary, NO_PROGRESS, shortCommand, toolName, toolTally, toolWhat } from '../hooks/activity'
import { uk } from '../hooks/words'
import type { Run } from '../types'

const PATHS = { root: '/w', xdg: '/run' }

describe('runs a command starts', () => {
  test('fe-check: its steps, a test-only run named by its specs', () => {
    const [all] = runsOfCommand('bash /w/.claude/scripts/fe-check.sh ISTL-7 2>&1 | tail -40', PATHS)
    expect(all).toMatchObject({ kind: 'check', key: 'ISTL-7', steps: ['tsc', 'lint', 'test'], label: 'fe-check · tsc lint test', log: '/run/istl-check/ISTL-7' })
    const [specs] = runsOfCommand('bash /w/.claude/scripts/fe-check.sh ISTL-7 tsc src/a.spec.ts src/b.spec.ts', PATHS)
    expect(specs?.steps).toEqual(['tsc', 'test'])
    const [one] = runsOfCommand('fe-check.sh ISTL-7 test src/a.spec.ts', PATHS)
    expect(one?.label).toBe('unit · 1 спек')
  })

  test("/dev-push's pre-flight: the full suite and the whole e2e suite, each with its own log", () => {
    const cmd = [
      'L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/ISTL-7"; mkdir -p "$L"',
      '( cd /w/.worktrees/ISTL-7 && npx ng test --no-watch ) >"$L/ship-suite.log" 2>&1 & S=$!',
      'bash .claude/scripts/e2e.sh run --all --key ISTL-7 --diff >"$L/ship-e2e.log" 2>&1 & E=$!',
      'wait $S; echo "suite rc=$?"; wait $E; echo "e2e rc=$?"',
    ].join('\n')
    const runs = runsOfCommand(cmd, PATHS)
    expect(runs.map(r => [r.kind, r.key, r.label, r.log, r.suffix])).toEqual([
      ['unit', 'ISTL-7', 'unit · весь набір', '/run/istl-logs/ISTL-7/ship-suite.log', ':unit'],
      ['e2e', 'ISTL-7', 'e2e · --all · diff', '/w/.claude/e2e/.artifacts/runs/ISTL-7/run.log', ':e2e'],
    ])
  })

  test('e2e.sh run with a capability; the other e2e.sh commands and plain commands start nothing', () => {
    expect(runsOfCommand('bash .claude/scripts/e2e.sh run search-filters --key ISTL-7', PATHS)[0]).toMatchObject({ label: 'e2e · search-filters', sig: 'e2e:search-filters', suffix: '' })
    expect(runsOfCommand('bash .claude/scripts/e2e.sh run --own --key ISTL-7', PATHS)[0]).toMatchObject({ label: 'e2e · --own', sig: 'e2e:--own' })
    expect(runsOfCommand('bash .claude/scripts/e2e.sh status', PATHS)).toEqual([])
    expect(runsOfCommand('git -C /w status', PATHS)).toEqual([])
  })

  test('a runner named inside a quoted pattern or message starts nothing; a quoted script path still runs', () => {
    expect(runsOfCommand('pgrep -fa "ng test|e2e.sh run" | grep -v pgrep', PATHS)).toEqual([])
    expect(runsOfCommand("grep -E 'e2e.sh run --all' /run/x.log; echo \"fe-check.sh ISTL-7 done\"", PATHS)).toEqual([])
    expect(runsOfCommand('bash "/w/.claude/scripts/fe-check.sh" ISTL-7 test "src/a.spec.ts"', PATHS)[0]).toMatchObject({ key: 'ISTL-7', label: 'unit · 1 спек' })
  })

  test('shell variables expand the way the runbooks write them', () => {
    expect(expandVars('${XDG_RUNTIME_DIR:-/tmp}/x/$K/${K}', { XDG_RUNTIME_DIR: '/run', K: 'a' })).toBe('/run/x/a/a')
    expect(expandVars('${NOPE:-/tmp}/x', {})).toBe('/tmp/x')
  })

  test('a backgrounded call names its task output; a notification names the task and how it ended', () => {
    expect(taskOutputOf('Command running in background with ID: b1. Output is being written to: /tmp/s/tasks/b1.output. You will be notified')).toBe('/tmp/s/tasks/b1.output')
    expect(taskOutputOf('RESULT: PASS')).toBe('')
    expect(parseTaskNotification('<task-notification>\n<task-id>b1</task-id>\n<status>completed</status>\n</task-notification>')).toEqual({ task: 'b1', status: 'completed' })
  })
})

describe('logs', () => {
  test('vitest: building, running, then the summary', () => {
    expect(parseVitest('❯ Building...\n').stage).toBe('building')
    expect(parseVitest('✔ Building...\nApplication bundle generation complete. [43.8 seconds]\n').stage).toBe('starting Vitest')
    expect(parseVitest('\u001b[46m RUN \u001b[49m v4.1.11 /w\n   × fails one\n').stage).toBe('running specs')
    expect(parseVitest(' RUN  v4.1.11 /w\n   × fails one\n').failed).toBe(1)
    const ok = parseVitest(' RUN  v4\n\n Test Files  112 passed (112)\n      Tests  1248 passed (1248)\n')
    expect(ok).toMatchObject({ isOver: true, passed: 1248, failed: 0, total: 1248, summary: '1248 пройшло' })
    const red = parseVitest(' Test Files  1 failed | 11 passed (12)\n      Tests  3 failed | 40 passed | 2 skipped (45)\n')
    expect(red).toMatchObject({ isOver: true, failed: 3, total: 45, summary: '3 впало у 1 файлі · 40 пройшло' })
    expect(parseVitest('✘ [ERROR] TS2304: Cannot find name\n')).toMatchObject({ isOver: true, summary: 'збірка впала · 1 помилка' })
  })

  test('playwright: the count, the last test, the footer', () => {
    const log = [
      '# e2e --all key=ISTL-7 started=1700000000',
      '  · auth admin: signing in at http://localhost:4201',
      'Running 63 tests using 1 worker',
      '  ✓   1 [chromium] › a/a.spec.ts:6:3 › Req › Scenario: First (5.7s)',
      'Internal error: step id not found: fixture@73',
      '  ✘   2 [chromium] › a/a.spec.ts:9:3 › Requirement: R › Scenario: The invisible rail (7.4s)',
      '  -   3 [chromium] › a/a.spec.ts:12:3 › Req › Skipped one',
    ].join('\n')
    const p = parsePlaywright(log)
    expect(p).toMatchObject({ key: 'ISTL-7', scope: '--all', startedAt: 1_700_000_000_000, exitCode: null })
    expect(p.progress).toMatchObject({ stage: 'running', done: 3, total: 63, passed: 1, failed: 1, skipped: 1, last: 'Skipped one', isLastFailed: false })
    expect(parsePlaywright(log.split('\n').slice(0, 2).join('\n')).progress.stage).toBe('signing in')
    const over = parsePlaywright(`${log}\n# exit 1\n`)
    expect(over.exitCode).toBe(1)
    expect(over.progress.summary).toBe('1 впало · 1 пройшло')
  })

  test('the verdict a finished call printed', () => {
    expect(verdictOf('check', '🟢 tsc\nRESULT: PASS in 40 s')).toBe('pass')
    expect(verdictOf('check', 'RESULT: FAIL (test) in 40 s')).toBe('fail')
    expect(verdictOf('check', 'RESULT: TIMEOUT (test) after 540 s')).toBe('timeout')
    expect(verdictOf('e2e', '\u001b[32mPASS (diff)\u001b[0m  --all — no NEW red')).toBe('pass')
    expect(verdictOf('e2e', 'FAIL  search-filters  (report: …)')).toBe('fail')
    expect(verdictOf('unit', 'whatever')).toBeNull()
  })

  test('fe-check stands at the step whose log moved last since the start', () => {
    expect(checkStage(['tsc', 'lint', 'test'], { tsc: 1000, lint: 3000, test: 500 }, 1000)).toBe('lint')
    // fix writes lint.log; an old log from an earlier run is not this run's
    expect(checkStage(['fix', 'tsc'], { lint: 5000, tsc: 100 }, 5000)).toBe('fix')
    expect(checkStage(['tsc'], { tsc: 100 }, 5000)).toBe('')
  })
})

describe('bars and clocks', () => {
  test('done bar: passed and failed in proportion, a head cell while tests remain', () => {
    expect(doneBar(10, 4, 63, 20)).toEqual({ pass: 3, fail: 1, head: 1, empty: 15 })
    expect(doneBar(63, 0, 63, 20)).toEqual({ pass: 20, fail: 0, head: 0, empty: 0 })
    expect(doneBar(0, 0, 0, 5)).toEqual({ pass: 0, fail: 0, head: 0, empty: 5 })
  })

  test('the sweeping block bounces between the ends', () => {
    expect([0, 1, 6, 7, 12].map(f => bounce(f, 10))).toEqual([0, 1, 6, 5, 0])
  })

  test('an estimate from the last run never claims done', () => {
    expect(estimate(30_000, 60_000)).toBe(0.5)
    expect(estimate(90_000, 60_000)).toBe(0.95)
    expect(estimate(10, undefined)).toBeNull()
  })

  test('clocks and ages read short', () => {
    expect(clock(75_000)).toBe('1:15')
    expect(clock(3_725_000)).toBe('1:02:05')
    expect(since(4_000)).toBe('4 с')
    expect(since(90_000)).toBe('1 хв 30 с')
  })

  test('a quiet log is slow, then stuck; a build is allowed longer', () => {
    expect(quietLevel('e2e', 'running', 30_000)).toBe('ok')
    expect(quietLevel('e2e', 'running', 200_000)).toBe('slow')
    expect(quietLevel('e2e', 'running', 400_000)).toBe('stuck')
    expect(quietLevel('unit', 'building', 200_000)).toBe('ok')
  })
})

const run = (over: Partial<Run>): Run => ({
  id: 'r', kind: 'unit', key: 'ISTL-7', label: 'unit', sig: 'unit:full', steps: [], log: '', task: '', taskOutput: '',
  agent: '', startedAt: 0, endedAt: 1, state: 'pass', progress: NO_PROGRESS, ...over,
})

test("visible runs: every running one, then the newest result per kind, this ticket's only", () => {
  const runs = [
    run({ id: 'a', state: 'running', endedAt: null, sig: 'e2e:--all' }),
    run({ id: 'b', sig: 'unit:full' }),
    run({ id: 'c', sig: 'unit:full' }),
    run({ id: 'd', sig: 'e2e:--all' }),
    run({ id: 'e', sig: 'check:tsc', key: 'ISTL-8' }),
  ]
  expect(visibleRuns(runs, 'ISTL-7').map(r => r.id)).toEqual(['a', 'b'])
})

// ── In the pane ──

const ok = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })

const world = (on: any, repo: string, files: Record<string, string>, mtimes: Record<string, number>) => {
  on('session.cwd', async () => ({ value: '/w' }) as never)
  on('env.get', async (_$: unknown, e: { name: string }) => ({ value: e.name === 'XDG_RUNTIME_DIR' ? '/run' : '/home/me' }) as never)
  on('ui.open', async () => ({ value: { isPlaced: true } }) as never)
  on('fs.read', async (_$: unknown, e: { path: string }) => {
    const text = files[e.path]
    if (text === undefined) throw new Error('ENOENT')
    return { value: text } as never
  })
  on('fs.stat', async (_$: unknown, e: { path: string }) => {
    const m = mtimes[e.path]
    if (m === undefined) throw new Error('ENOENT')
    return { value: { kind: 'file', size: 1, mtimeMs: m, isLink: false } } as never
  })
  on('process.run', async (_$: unknown, e: { argv: readonly string[] }) => {
    const args = e.argv.slice(3).join(' ')
    if (args === 'rev-parse --show-toplevel') return ok(`${repo}\n`)
    if (args === 'rev-parse --abbrev-ref HEAD') return ok('feature/x\n')
    return ok('')
  })
}

const mountFolded = ($: any) =>
  $.ui.mount({ plugin: 'dev-hud', surface: 'terminal', component: 'Pane', requestId: 'dev-hud', props: { title: 'Diff', isFocused: false, bodyColumns: 100, placement: 'dock' } })
// The runs and the subagents start folded to one line each; these tests read them opened.
const mountPane = async ($: any) => {
  const ui = await mountFolded($)
  if (await ui.find({ type: 'Button', key: 'tests-fold' })) await ui.press({ key: 'tests-fold' })
  if (await ui.find({ type: 'Button', key: 'agents-fold' })) await ui.press({ key: 'agents-fold' })
  return ui
}

test('a foreground fe-check shows its steps and a clock while it runs, then its result', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_000_000 })
  mock.store(on)
  const t0 = time.now()
  world(on, '/w/.worktrees/ISTL-20', {}, { '/run/istl-check/ISTL-20/tsc.log': t0 + 1000, '/run/istl-check/ISTL-20/lint.log': t0 + 2000 })
  let release: (v: unknown) => void = () => undefined
  on('tool.call', async (_$, e) =>
    (e.tool === 'Bash' ? new Promise(r => { release = r }) : { result: { text: 'ok' } }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-implement ISTL-20' } as never)

  const call = $.tool.call({ tool: 'Bash', command: 'bash /w/.claude/scripts/fe-check.sh ISTL-20 tsc lint test' } as never)
  await time.advance(2_000)
  // folded: the run in one line, with its clock
  const ui = await mountFolded($)
  expect(await ui.find({ type: 'Text', text: '✓ tsc' })).toBeFalsy()
  expect(await ui.find({ type: 'Text', text: /0:02/ })).toBeTruthy()
  await ui.press({ key: 'tests-fold' })
  // unfolded, the steps are named once — in the step line, not again in the head
  expect(await ui.find({ type: 'Text', text: /fe-check · tsc lint test/ })).toBeFalsy()
  expect(await ui.find({ type: 'Text', text: 'fe-check' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '✓ tsc' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /lint$/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '0:02' })).toBeTruthy()

  release({ result: { stdout: '🟢 tsc\n🟢 lint\n🟢 test\nRESULT: PASS in 3 s', stderr: '', interrupted: false } })
  await call
  expect(await ui.find({ type: 'Text', text: /усе зелене/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /fe-check · tsc lint test/ })).toBeTruthy()
})

test('a backgrounded e2e run counts its tests from the run log, waits on the lock first, and ends with its footer', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_100_000 })
  mock.store(on)
  const t0 = time.now()
  const RUN = '/w/.claude/e2e/.artifacts/runs/ISTL-21/run.log'
  const files: Record<string, string> = {
    // an earlier run on the same serve (slot) still holds its lock
    [RUN]: `# e2e --all key=ISTL-21 started=${Math.floor(t0 / 1000) - 60}\nRunning 40 tests using 1 worker\n  ✓   1 [chromium] › a › b (1s)\n`,
  }
  const mtimes: Record<string, number> = { [RUN]: t0 }
  world(on, '/w/.worktrees/ISTL-21', files, mtimes)
  on('tool.call', async (_$, e) =>
    (e.tool === 'Bash'
      ? { result: { stdout: 'Command running in background with ID: b7. Output is being written to: /tmp/t/b7.output. You will be notified', stderr: '', interrupted: false, backgroundTaskId: 'b7' } }
      : { result: { text: 'ok' } }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-push ISTL-21' } as never)

  await $.tool.call({ tool: 'Bash', command: 'bash .claude/scripts/e2e.sh run --all --key ISTL-21 --diff', run_in_background: true } as never)
  await time.advance(2_000)
  const ui = await mountPane($)
  expect(await ui.find({ type: 'Text', text: /чекає черги e2e · ISTL-21 1\/40 ще йде/ })).toBeTruthy()

  // the lock is ours: the log is rewritten with our header
  files[RUN] = [
    `# e2e --all key=ISTL-21 started=${Math.floor(time.now() / 1000)}`,
    'Running 4 tests using 1 worker',
    '  ✓   1 [chromium] › a.spec.ts:1:1 › R › Scenario: One (1s)',
    '  ✘   2 [chromium] › a.spec.ts:2:1 › R › Scenario: Two (1s)',
  ].join('\n')
  mtimes[RUN] = time.now()
  await time.advance(2_000)
  expect(await ui.find({ type: 'Text', text: /2\/4/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '  ✓1' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: ' ✗1' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: 'Two' })).toBeTruthy()

  // the footer says exit 1, but --diff has not judged the red yet: not a failure
  files[RUN] = `${files[RUN]}\n  ✓   3 [chromium] › a › Three (1s)\n  ✓   4 [chromium] › a › Four (1s)\n# exit 1\n`
  await time.advance(2_000)
  expect(await ui.find({ type: 'Text', text: /4\/4/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 впало/ })).toBeFalsy()

  // its one red was red elsewhere too: the run passes
  files['/tmp/t/b7.output'] = 'DIFF new-red=0 known-red=1\n  🟠 KNOWN  a › Two — red on ISTL-9 too\nPASS (diff)  --all — no NEW red\n'
  await time.advance(2_000)
  expect(await ui.find({ type: 'Text', text: /нових червоних 0 · відомих 1/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: '✓ ' })).toBeTruthy()
})

test('a background task notification ends a run whose log never said so', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_200_000 })
  mock.store(on)
  world(on, '/w/.worktrees/ISTL-22', {}, {})
  on('tool.call', async (_$, e) =>
    (e.tool === 'Bash'
      ? { result: { stdout: 'Command running in background with ID: b8. Output is being written to: /tmp/t/b8.output.', stderr: '', interrupted: false, backgroundTaskId: 'b8' } }
      : { result: { text: 'ok' } }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-push ISTL-22' } as never)
  await $.tool.call({ tool: 'Bash', command: 'cd /w/.worktrees/ISTL-22 && npx ng test --no-watch', run_in_background: true } as never)
  await time.advance(1_000)
  const ui = await mountPane($)
  expect(await ui.find({ type: 'Text', text: 'unit · весь набір' })).toBeTruthy()
  await $.prompt.submit({ text: '<task-notification>\n<task-id>b8</task-id>\n<status>killed</status>\n</task-notification>', origin: { kind: 'task-notification' } } as never)
  expect(await ui.find({ type: 'Text', text: /зупинено/ })).toBeTruthy()
})

test('a subagent shows while it works: its type, its tool calls, its clock', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_300_000 })
  mock.store(on)
  world(on, '/w/.worktrees/ISTL-23', {}, {})
  on('agent.spawn', async () => ({ model: 'm', agentId: 'ag1' }) as never)
  on('agent.list', async () => ({ value: [{ id: 'ag1', type: 'implementer', description: 'Fix round 1', status: 'running' }] }) as never)
  on('tool.call', async () => ({ result: { text: 'ok' } }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-implement ISTL-23' } as never)

  await $.agent.spawn({ prompt: 'go', subagentType: 'implementer', description: 'Fix round 1' } as never)
  await $.tool.call({ tool: 'Read', file_path: '/w/a.ts', agentId: 'ag1' } as never)
  await $.tool.call({ tool: 'Edit', file_path: '/w/src/b.ts', old_string: 'x', new_string: 'y', agentId: 'ag1' } as never)
  await time.advance(5_000)
  // folded: who, its clock, what it does
  const ui = await mountFolded($)
  expect(await ui.find({ type: 'Text', text: 'implementer' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /0:05/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /перед тим/ })).toBeFalsy()
  await ui.press({ key: 'agents-fold' })
  expect(await ui.find({ type: 'Text', text: 'Fix round 1' })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /зараз\s+думає 5 с/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /перед тим\s+Edit\s+b\.ts/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /^\s+Read\s+a\.ts$/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /усього\s+2 виклики\s+Edit 1 · Read 1$/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /змінив\s+b\.ts/ })).toBeTruthy()
})

test('a tool call told in a few words', () => {
  expect(toolWhat('Bash', { command: 'bash /home/me/w/.claude/scripts/e2e.sh run coupon-club-landing --key ISTL-7\nmore' })).toBe('bash e2e.sh run coupon-club-landing --key ISTL-7')
  expect(toolWhat('Bash', { command: 'git diff', description: 'Show the fix delta' })).toBe('Show the fix delta')
  expect(shortCommand('W=/home/me/.worktrees/ISTL-7/src/app/pages/a; git -C $W diff --stat')).toBe('git -C $W diff --stat')
  expect(shortCommand('W=/x && cd /x/y && cat "/x/y/a.ts"')).toBe('cat "a.ts"')
  expect(toolWhat('Read', { file_path: '/w/src/app/a.component.ts' })).toBe('a.component.ts')
  expect(toolWhat('Grep', { pattern: 'ngOnInit', path: '/w/src' })).toBe('«ngOnInit» у src')
  expect(toolWhat('Skill', { skill: 'dev-e2e', args: 'ISTL-7' })).toBe('dev-e2e ISTL-7')
  expect(toolWhat('mcp__mongodb__find', { collection: 'x' })).toBe('')
  expect(toolWhat('Bash', { command: 'x'.repeat(200) }).length).toBe(80)
  expect(toolName('mcp__claude_ai_Atlassian__getJiraIssue')).toBe('getJiraIssue')
  expect(toolTally({ Read: 2, Bash: 5, Edit: 2 })).toBe('Bash 5 · Edit 2 · Read 2')
})

describe('what a command really runs', () => {
  test('a runner inside a heredoc body is data, not a run', () => {
    const commit = "git commit -F - <<'EOF'\nfix: fe-check.sh ISTL-7 test, e2e.sh run search-filters --key ISTL-7.\nEOF"
    expect(runsOfCommand(commit, PATHS)).toEqual([])
    expect(runsOfCommand("cat > SKILL.md <<'EOF'\nnpx ng test --no-watch\nEOF\nbash .claude/scripts/fe-check.sh ISTL-7 tsc", PATHS).map(r => r.kind)).toEqual(['check'])
  })

  test('the e2e scope stands anywhere among the flags; --url picks its origin slot', () => {
    const [r] = runsOfCommand('bash .claude/scripts/e2e.sh run --key ISTL-7 search-filters --grep Smoke', PATHS)
    expect([r?.label, r?.sig, r?.log]).toEqual(['e2e · search-filters', 'e2e:search-filters', '/w/.claude/e2e/.artifacts/runs/ISTL-7/run.log'])
    const [u] = runsOfCommand('bash .claude/scripts/e2e.sh run static-assets --url http://localhost:4204', PATHS)
    expect(u?.log).toBe('/w/.claude/e2e/.artifacts/runs/localhost-4204/run.log')
    expect(runsOfCommand('e2e.sh run --key ISTL-7. x', PATHS)[0]?.key).toBe('')
  })

  test("RESULT: is fe-check's verdict only", () => {
    expect(verdictOf('e2e', 'RESULT: PASS in 3 s\nFAIL  search-filters')).toBe('fail')
    expect(verdictOf('e2e', 'RESULT: FAIL (test) in 3 s')).toBeNull()
  })

  test('a run that lost its call is given up on: foreground past the Bash ceiling, background long silent', () => {
    const fg = run({ state: 'running', endedAt: null, startedAt: 0 })
    expect(isAbandoned(fg, 600_000)).toBe(false)
    expect(isAbandoned(fg, 700_000)).toBe(true)
    const bg = run({ state: 'running', endedAt: null, startedAt: 0, task: 'b1', progress: { ...NO_PROGRESS, liveAt: 1_000_000 } })
    expect(isAbandoned(bg, 1_500_000)).toBe(false)
    expect(isAbandoned(bg, 2_300_000)).toBe(true)
  })
})

test('a refused call is not run: a stale log never gives it a verdict', async ($, on) => {
  const time = mock.clock(on, { now: 1_700_000_400_000 })
  mock.store(on)
  const LOG = '/run/istl-logs/ISTL-24/ship-suite.log'
  world(on, '/w/.worktrees/ISTL-24', { [LOG]: ' Test Files  1 failed (1)\n      Tests  1 failed (1)\n' }, { [LOG]: time.now() - 86_400_000 })
  on('tool.call', async (_$, e) => (e.tool === 'Bash' ? { deny: 'no' } : { result: { text: 'ok' } }) as never)
  on('prompt.submit', async (_$, e) => ({ text: e.text }) as never)
  await $.prompt.submit({ text: '/dev-push ISTL-24' } as never)
  await $.tool.call({ tool: 'Bash', command: `( cd /w/.worktrees/ISTL-24 && npx ng test --no-watch ) >"${LOG}" 2>&1` } as never)
  const ui = await mountPane($)
  expect(await ui.find({ type: 'Text', text: /не запускався/ })).toBeTruthy()
  expect(await ui.find({ type: 'Text', text: /1 впало/ })).toBeFalsy()
})

test('a runner named in prose is no run, and one an older version recorded so is hidden', () => {
  expect(runsOfCommand('echo "x" && e2e.sh run ` ended', PATHS)).toEqual([])
  expect(runsOfCommand('see e2e.sh run `: for details', PATHS)).toEqual([])
  const junk = run({ id: 'j', kind: 'e2e', sig: 'e2e:`', label: 'e2e · `' })
  const real = run({ id: 'r', kind: 'e2e', sig: 'e2e:static-assets', label: 'e2e · static-assets' })
  expect([isRealRun(junk), isRealRun(real)]).toEqual([false, true])
  expect(visibleRuns([junk, real], 'ISTL-7').map(r => r.id)).toEqual(['r'])
})

test("Ukrainian counts and fe-check's own account of a failure", () => {
  expect([1, 2, 5, 11, 21, 22, 112].map(n => uk(n, 'файл', 'файли', 'файлів'))).toEqual([
    '1 файл', '2 файли', '5 файлів', '11 файлів', '21 файл', '22 файли', '112 файлів',
  ])
  expect(checkSummary('🔴 lint\nRESULT: FAIL (lint test) in 40 s', '5 пройшло')).toBe('не пройшло: lint, test · 5 пройшло')
  expect(checkSummary('RESULT: TIMEOUT (test) after 540 s', '')).toBe('тайм-аут на test')
  expect(checkSummary('RESULT: PASS in 3 s', '')).toBe('усе зелене')
})
