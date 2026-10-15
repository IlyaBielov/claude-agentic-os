import type { Run, RunKind, RunProgress, RunState } from '../types'

// What runs right now, read from what the runners already write: the Bash command
// that starts a run, its log (fe-check's per-step logs, a redirected suite log, the
// e2e run log), and the call's own output when it returns. Pure functions only; the
// reads and the timer live in register.tsx.

const KEY = '[A-Z][A-Z0-9]+-\\d+'
const KEY_RE = new RegExp(`\\b(${KEY})\\b`)

export const NO_PROGRESS: RunProgress = {
  stage: '', done: null, total: null, passed: 0, failed: 0, skipped: 0,
  last: '', isLastFailed: false, summary: '', liveAt: null, holder: '',
}

export type RunSpec = Pick<Run, 'kind' | 'key' | 'label' | 'sig' | 'steps' | 'log'> & { suffix: string }

export type Paths = { root: string; xdg: string }

const CHECK_STEPS = new Set(['tsc', 'lint', 'fix', 'test', 'suite', 'warm', 'cold', 'ac'])

// `L="${XDG_RUNTIME_DIR:-/tmp}/istl-logs/X"` then `"$L/ship-suite.log"`: the shell's own
// expansion, for the plain assignments and the one env var the runbooks use.
export const expandVars = (text: string, vars: Readonly<Record<string, string>>): string =>
  text
    .replace(/\$\{([A-Za-z_]\w*):-([^}]*)\}/g, (_m, name: string, dflt: string) => vars[name] || dflt)
    .replace(/\$\{([A-Za-z_]\w*)\}|\$([A-Za-z_]\w*)/g, (_m, a: string | undefined, b: string | undefined) => vars[a ?? b ?? ''] ?? '')

const assignments = (command: string, base: Readonly<Record<string, string>>) => {
  const vars: Record<string, string> = { ...base }
  for (const m of command.matchAll(/(?:^|[\s;&(])([A-Za-z_]\w*)=(?:"([^"]*)"|'([^']*)'|([^\s;&|)]+))/g)) {
    const name = m[1] ?? ''
    vars[name] = m[3] !== undefined ? m[3] : expandVars(m[2] ?? m[4] ?? '', vars)
  }
  return vars
}

// The file a stretch of a command writes its stdout to: `>"$L/x.log"` · `> x.log` · `&>x.log`.
const redirectIn = (text: string, vars: Readonly<Record<string, string>>) => {
  const m = /(?:^|[^0-9&>])&?>{1,2}\s*(?:"([^"]+)"|'([^']+)'|([^\s;&|)]+))/.exec(text)
  const target = m === null ? '' : (m[1] ?? m[2] ?? m[3] ?? '')
  return target === '' || target.startsWith('/dev/') ? '' : expandVars(target, vars)
}

import { uk } from './words'

// A runner named inside a quoted string is a pattern or a message, not a run:
// `pgrep -fa "ng test|e2e.sh run"`, `grep -E 'e2e.sh run' x.log`. Blank those strings (same length,
// so offsets still point into the command); a quoted script path (`"$W/fe-check.sh"`) stays.
// A heredoc body is data too (a commit message, a SKILL.md being written): blank it the same way.
const maskQuoted = (command: string) =>
  command
    .replace(/(<<-?\s*(['"]?)(\w+)\2[^\n]*\n)([\s\S]*?)(\n[ \t]*\3[ \t]*(?:\n|$))/g, (_m, open: string, _q: string, _w: string, body: string, close: string) =>
      `${open}${body.replace(/[^\n]/g, ' ')}${close}`)
    .replace(/"(?:[^"\\]|\\.)*"|'[^']*'/g, s => (/\.(?:sh|spec\.ts)["']$/.test(s) ? s : s[0] + ' '.repeat(s.length - 2) + s[0]))

const KEY_ONLY = new RegExp(`^${KEY}$`)
// A capability folder, --all or --own (the ticket's own pending tests): anything else (a backtick, a
// colon) came from prose, not a run.
const SCOPE_RE = /^(?:--all|--own|[a-z0-9][a-z0-9-]*)$/
const e2eScope = (rest: string) => {
  const args = rest.split(/\s+/).filter(a => a !== '').map(a => a.replace(/^["']|["']$/g, ''))
  if (args.includes('--own')) return '--own'
  return args.find((a, i) => !a.startsWith('-') && !/^\d*>/.test(a) && !/^\d*>/.test(args[i - 1] ?? '') && !E2E_VALUED.has(args[i - 1] ?? '')) ?? '--all'
}
// e2e.sh run's flags that take a value: the scope is the first word that is neither.
const E2E_VALUED = new Set(['--key', '--url', '--grep', '--port'])

// e2e.sh's run slot for a keyless run: the origin of --url, as its use_slot() spells it.
const originSlot = (url: string) => url.replace(/^[a-z]+:\/\//, '').replace(/\/.*$/, '').replace(/[^A-Za-z0-9]+/g, '-')

/** The runs a Bash command starts: fe-check.sh, e2e.sh run, a bare ng test; [] for anything else. */
export const runsOfCommand = (raw: string, paths: Paths): RunSpec[] => {
  const vars = assignments(raw, { XDG_RUNTIME_DIR: paths.xdg })
  const command = maskQuoted(raw)
  const out: RunSpec[] = []

  const check = new RegExp(`fe-check\\.sh["']?\\s+(${KEY})([^;&|\\n]*)`).exec(command)
  if (check !== null) {
    const key = check[1] ?? ''
    const args = (check[2] ?? '').split(/\s+/).map(a => a.replace(/^["']|["']$/g, '')).filter(a => a !== '' && !a.startsWith('>') && !a.startsWith('2>'))
    const specs = args.filter(a => a.endsWith('.spec.ts'))
    let steps = args.filter(a => CHECK_STEPS.has(a))
    if (steps.length === 0) steps = ['tsc', 'lint', 'test']
    if (specs.length > 0 && !steps.includes('test')) steps = [...steps, 'test']
    const isTestOnly = steps.length === 1 && steps[0] === 'test'
    // `ac <n>` — one criterion's unit specs: the number rides the label, the step stays `ac` (its log is ac.log)
    const acN = steps.includes('ac') ? (args[args.indexOf('ac') + 1] ?? '') : ''
    const shown = steps.map(s => (s === 'ac' && acN !== '' ? `ac ${acN}` : s))
    out.push({
      kind: 'check',
      key,
      label: isTestOnly ? `unit · ${specs.length > 0 ? uk(specs.length, 'спек', 'спеки', 'спеків') : 'зачеплені спеки'}` : `fe-check · ${shown.join(' ')}`,
      sig: `check:${shown.join('+')}`,
      steps,
      log: `${paths.xdg}/istl-check/${key}`,
      suffix: '',
    })
  }

  const ng = /\bng test\b/.exec(command)
  if (check === null && ng !== null) {
    const after = raw.slice(ng.index)
    const isFull = !/--include\b|\.spec\.ts\b/.test(after.split(/[;&|]/)[0] ?? '')
    out.push({
      kind: 'unit',
      key: new RegExp(`\\.worktrees/(${KEY})`).exec(raw)?.[1] ?? KEY_RE.exec(raw)?.[1] ?? '',
      label: `unit · ${isFull ? 'весь набір' : 'частина спеків'}`,
      sig: `unit:${isFull ? 'full' : 'some'}`,
      steps: [],
      log: redirectIn(after, vars),
      suffix: ':unit',
    })
  }

  const e2e = /e2e\.sh\s+run\b([^;&|\n]*)/.exec(command)
  if (e2e !== null && SCOPE_RE.test(e2eScope(e2e[1] ?? ''))) {
    const args = (e2e[1] ?? '').split(/\s+/).filter(a => a !== '').map(a => a.replace(/^["']|["']$/g, ''))
    const scope = e2eScope(e2e[1] ?? '')
    const valueOf = (flag: string) => (args.includes(flag) ? (args[args.indexOf(flag) + 1] ?? '') : '')
    const key = KEY_ONLY.test(valueOf('--key')) ? valueOf('--key') : ''
    const url = valueOf('--url')
    out.push({
      kind: 'e2e',
      key,
      label: `e2e · ${scope}${args.includes('--diff') ? ' · diff' : ''}`,
      sig: `e2e:${scope}`,
      steps: [],
      // e2e.sh writes each run SLOT's log: the --key, else the origin of --url; with neither it picks
      // the serve itself, and only the `.artifacts/run.log` link to the newest slot is left to read.
      log: key !== '' || url !== ''
        ? `${paths.root}/.claude/e2e/.artifacts/runs/${key !== '' ? key : originSlot(url)}/run.log`
        : `${paths.root}/.claude/e2e/.artifacts/run.log`,
      suffix: out.length > 0 ? ':e2e' : '',
    })
  }
  // One call that runs two suites gives each its own id; a single run keeps the call's.
  if (out.length === 1 && out[0] !== undefined) out[0] = { ...out[0], suffix: '' }
  return out
}

/** `Output is being written to: /tmp/…/tasks/b1.output.` → that path; '' when the call was not backgrounded. */
export const taskOutputOf = (text: string) => /Output is being written to: (\S+?\.output)/.exec(text)?.[1] ?? ''

// `<task-notification> <task-id>b1</task-id> … <status>completed</status>`
export const parseTaskNotification = (text: string): { task: string; status: string } | null => {
  const task = /<task-id>([^<]+)<\/task-id>/.exec(text)?.[1]
  const status = /<status>([^<]+)<\/status>/.exec(text)?.[1]
  return task === undefined || status === undefined ? null : { task: task.trim(), status: status.trim() }
}

// eslint-disable-next-line no-control-regex
export const stripAnsi = (text: string) => text.replace(/\u001b\[[0-9;?]*[A-Za-z]/g, '')

const count = (text: string, word: string) => Number(new RegExp(`(\\d+) ${word}`).exec(text)?.[1] ?? 0)

/** The Angular unit-test builder's log (Vitest): build, run, then the `Test Files` / `Tests` summary. */
// `× describe > name 12ms` while it runs, `FAIL  src/a.spec.ts > describe > name` in the summary: the test's own name.
export const vitestFailures = (log: string): string[] => {
  const out: string[] = []
  for (const m of log.matchAll(/^\s*(?:×|FAIL)\s+(.+?)\s*$/gm)) {
    const parts = (m[1] ?? '').replace(/\s+\d+(?:\.\d+)?\s*m?s$/, '').split(' > ')
    // `FAIL  src/a.spec.ts` alone names a file, not a test.
    if (parts.length < 2 && /\.spec\.ts\b/.test(parts[0] ?? '')) continue
    const name = (parts[parts.length - 1] ?? '').trim()
    if (name !== '' && !out.includes(name)) out.push(name)
  }
  return out
}

export const parseVitest = (raw: string): Partial<RunProgress> & { isOver: boolean } => {
  const log = stripAnsi(raw)
  const tests = /^\s*Tests\s+(.+)$/m.exec(log)?.[1]
  const failures = vitestFailures(log)
  if (tests !== undefined) {
    const passed = count(tests, 'passed')
    const failed = count(tests, 'failed')
    const skipped = count(tests, 'skipped') + count(tests, 'todo')
    const total = Number(/\((\d+)\)\s*$/.exec(tests)?.[1] ?? passed + failed + skipped)
    const files = /^\s*Test Files\s+(.+)$/m.exec(log)?.[1] ?? ''
    const failedFiles = count(files, 'failed')
    return {
      isOver: true,
      stage: '',
      done: total,
      total,
      passed,
      failed,
      skipped,
      failures,
      summary: failed > 0
        ? `${failed} впало${failedFiles > 0 ? ` у ${uk(failedFiles, 'файлі', 'файлах', 'файлах')}` : ''} · ${passed} пройшло`
        : `${passed} пройшло${skipped > 0 ? ` · ${skipped} пропущено` : ''}`,
    }
  }
  if (/✘ \[ERROR\]|Application bundle generation failed/.test(log)) {
    const errors = (log.match(/✘ \[ERROR\]/g) ?? []).length
    return { isOver: true, stage: '', summary: `збірка впала${errors > 0 ? ` · ${uk(errors, 'помилка', 'помилки', 'помилок')}` : ''}`, failed: Math.max(1, errors) }
  }
  // While it runs the reporter prints the failures only: `× name` per failed test.
  const failedSoFar = (log.match(/^\s*×\s/gm) ?? []).length
  if (/^\s*RUN\s+v/m.test(log)) return { isOver: false, stage: 'running specs', failed: failedSoFar, failures }
  if (/bundle generation complete/.test(log)) return { isOver: false, stage: 'starting Vitest' }
  if (/Building/.test(log)) return { isOver: false, stage: 'building' }
  return { isOver: false, stage: 'starting' }
}

/** The e2e run log e2e.sh writes: a `# e2e` header, Playwright's list reporter, a `# exit` footer. */
export const parsePlaywright = (raw: string) => {
  const log = stripAnsi(raw)
  const head = /^# e2e (\S+) key=(\S*) started=(\d+)/m.exec(log)
  const exit = /^# exit (\d+)/m.exec(log)
  const total = /Running (\d+) tests? using/.exec(log)
  const status = new Map<number, string>()
  let last = ''
  let isLastFailed = false
  const names = new Map<number, string>()
  for (const m of log.matchAll(/^\s*(✓|✘|-|ok|x)\s+(\d+)\s+(.*?)\s*$/gm)) {
    const mark = m[1] === 'ok' ? '✓' : m[1] === 'x' ? '✘' : (m[1] ?? '')
    status.set(Number(m[2]), mark)
    const name = (m[3] ?? '').replace(/\s+\((?:retry #\d+|\d[\d.]*m?s)\)/g, '')
    last = name.slice(name.lastIndexOf(' › ') + 1).replace(/^›?\s*/, '').replace(/^Scenario:\s*/, '')
    names.set(Number(m[2]), last)
    isLastFailed = mark === '✘'
  }
  // A retried test counts by its last attempt, as its status does.
  const failures = [...new Set([...status].filter(([, mark]) => mark === '✘').map(([n]) => names.get(n) ?? ''))].filter(n => n !== '')
  const marks = [...status.values()]
  const passed = marks.filter(s => s === '✓').length
  const failed = marks.filter(s => s === '✘').length
  const skipped = marks.filter(s => s === '-').length
  const diff = /DIFF new-red=(\d+) known-red=(\d+)/.exec(log)
  const stage = exit !== null ? '' : total !== null ? 'running' : /· auth /.test(log) ? 'signing in' : 'starting'
  return {
    key: head?.[2] ?? '',
    scope: head?.[1] ?? '',
    startedAt: head === null ? null : Number(head[3]) * 1000,
    exitCode: exit === null ? null : Number(exit[1]),
    progress: {
      stage,
      done: status.size,
      total: total === null ? null : Number(total[1]),
      passed,
      failed,
      skipped,
      last,
      isLastFailed,
      failures,
      summary: diff !== null
        ? `нових червоних ${diff[1]} · відомих ${diff[2]}`
        : exit !== null
          ? failed > 0 ? `${failed} впало · ${passed} пройшло` : `${passed} пройшло${skipped > 0 ? ` · ${skipped} пропущено` : ''}`
          : '',
    } satisfies Partial<RunProgress>,
  }
}

/** The verdict a finished call printed: fe-check's `RESULT:`, e2e.sh's `PASS` / `FAIL` / `DIFF`. */
export const verdictOf = (kind: RunKind, text: string): RunState | null => {
  const out = stripAnsi(text)
  // RESULT: is fe-check's own line: in `fe-check.sh … && e2e.sh run …` it is not the e2e run's verdict.
  if (kind === 'check') {
    const result = /^RESULT: (PASS|FAIL|TIMEOUT)/m.exec(out)?.[1]
    return result === undefined ? null : result === 'PASS' ? 'pass' : result === 'FAIL' ? 'fail' : 'timeout'
  }
  if (kind === 'e2e') {
    if (/^(?:PASS|PASS \(diff\))\s/m.test(out)) return 'pass'
    if (/^(?:FAIL|ERROR)\b/m.test(out)) return 'fail'
  }
  return null
}

/** fe-check's stage: the step whose log was written last since the run began. */
export const checkStage = (steps: readonly string[], mtimes: Readonly<Record<string, number | null>>, startedAt: number) => {
  let stage = ''
  let at = 0
  for (const step of steps) {
    const file = step === 'fix' ? 'lint' : step
    const m = mtimes[file] ?? null
    if (m !== null && m >= startedAt - 1000 && m >= at) { stage = step; at = m }
  }
  return stage
}

// 75 s → 1:15 · 3725 s → 1:02:05
export const clock = (ms: number) => {
  const s = Math.max(0, Math.floor(ms / 1000))
  const hms = s >= 3600 ? [Math.floor(s / 3600), Math.floor(s / 60) % 60, s % 60] : [Math.floor(s / 60), s % 60]
  return hms.map((n, i) => (i === 0 ? String(n) : String(n).padStart(2, '0'))).join(':')
}

// 4 s → 4 с · 90 s → 1 хв 30 с · 2 h → 2 год
export const since = (ms: number) => {
  const s = Math.max(0, Math.floor(ms / 1000))
  if (s < 60) return `${s} с`
  if (s < 3600) return s % 60 === 0 || s >= 600 ? `${Math.floor(s / 60)} хв` : `${Math.floor(s / 60)} хв ${s % 60} с`
  return `${Math.floor(s / 3600)} год`
}

/** fe-check's own account of its end: the steps that failed, else the tests' tally. */
export const checkSummary = (text: string, tests: string) => {
  const m = /^RESULT: (PASS|FAIL|TIMEOUT)(?: \(([^)]*)\))?/m.exec(stripAnsi(text))
  if (m === null) return tests
  if (m[1] === 'FAIL') return `не пройшло: ${(m[2] ?? '').trim().split(/\s+/).join(', ')}${tests !== '' ? ` · ${tests}` : ''}`
  if (m[1] === 'TIMEOUT') return `тайм-аут на ${m[2] ?? 'кроці'}`
  return tests !== '' ? tests : 'усе зелене'
}

export const SPINNER = ['⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'] as const
export const spinner = (frame: number) => SPINNER[((frame % SPINNER.length) + SPINNER.length) % SPINNER.length] ?? '⠋'

export type Cells = { pass: number; fail: number; head: number; empty: number }

/** A bar of tests done: passed and failed cells in proportion, a live head cell, the rest to go. */
export const doneBar = (passed: number, failed: number, total: number, cells: number): Cells => {
  if (total <= 0) return { pass: 0, fail: 0, head: 0, empty: cells }
  const done = Math.min(total, passed + failed)
  const filled = Math.min(cells, Math.floor((cells * done) / total))
  let fail = failed === 0 ? 0 : Math.max(1, Math.round((filled * failed) / Math.max(1, done)))
  fail = Math.min(fail, filled)
  const head = done < total && filled < cells ? 1 : 0
  return { pass: filled - fail, fail, head, empty: cells - filled - head }
}

/** A share of `cells` from a fraction, the head cell where the work stands. */
export const fractionBar = (fraction: number, cells: number): Cells => {
  const filled = Math.min(cells, Math.floor(Math.max(0, Math.min(1, fraction)) * cells))
  const head = filled < cells ? 1 : 0
  return { pass: filled, fail: 0, head, empty: cells - filled - head }
}

/** Where a block of `size` cells sits on frame `frame`, bouncing across `cells`: an indeterminate bar. */
export const bounce = (frame: number, cells: number, size = 4) => {
  const span = Math.max(1, cells - size)
  const p = frame % (2 * span)
  return p <= span ? p : 2 * span - p
}

/** How far along a run is by its last duration; null with no history. Never claims done. */
export const estimate = (elapsed: number, last: number | undefined) =>
  last === undefined || last <= 0 ? null : Math.min(0.95, elapsed / last)

const STALE_MS: Record<RunKind, number> = { check: 120_000, unit: 150_000, e2e: 120_000 }

/** How long a running run's log has been quiet, judged against what is normal for its kind. */
export const quietLevel = (kind: RunKind, stage: string, quietMs: number): 'ok' | 'slow' | 'stuck' => {
  // A build or a lock wait prints nothing for a long time by design.
  const limit = STALE_MS[kind] * (/building|lock|starting/.test(stage) ? 2 : 1)
  return quietMs < limit ? 'ok' : quietMs < limit * 3 ? 'slow' : 'stuck'
}

// Bash's foreground ceiling is 600 s: a foreground run past it lost its call (a reload, a skipped hook).
const FOREGROUND_MAX_MS = 660_000
// A backgrounded run with no sign of life this long was killed without a notification
// (a synchronous subagent's command ends with its final answer, and nothing says so).
const BACKGROUND_SILENT_MS = 1_200_000

/** A run that will never report its end on its own, to be closed as stopped. */
export const isAbandoned = (run: Run, now: number) =>
  run.state === 'running' &&
  (run.task === '' ? now - run.startedAt > FOREGROUND_MAX_MS : now - (run.progress.liveAt ?? run.startedAt) > BACKGROUND_SILENT_MS)

/**
 * A run an older version recorded from a command that only named a runner (`e2e · \``): its
 * kind of run is no real scope, and it would sit in the list as its own "newest result".
 */
export const isRealRun = (run: Run) => run.kind !== 'e2e' || SCOPE_RE.test(run.sig.slice('e2e:'.length))

/** The runs to show for a ticket: every running one, then the newest result per kind of run. */
export const visibleRuns = (runs: readonly Run[], key: string): Run[] => {
  const mine = runs.filter(r => isRealRun(r) && (key === '' || r.key === '' || r.key === key))
  const running = mine.filter(r => r.state === 'running')
  const seen = new Set(running.map(r => r.sig))
  const results: Run[] = []
  for (const r of mine) {
    if (r.state === 'running' || seen.has(r.sig)) continue
    seen.add(r.sig)
    results.push(r)
  }
  return [...running, ...results.slice(0, 3)]
}

// ── A subagent's tool calls, told in a few words ──
/** `mcp__server__tool` → `tool`; a built-in keeps its name. */
export const toolName = (tool: string) => (tool.startsWith('mcp__') ? tool.split('__').slice(2).join('__') || tool : tool)

const WHAT_MAX = 80
/** `W=/a/b cd /a/b && bash /x/e2e.sh run` → `bash e2e.sh run`. */
export const shortCommand = (cmd: string) =>
  cmd
    .replace(/^(?:\w+=(?:'[^']*'|"[^"]*"|[^\s;&]*)(?:\s*(?:;|&&)\s*|\s+))+/, '')
    .replace(/^cd \S+\s*(?:;|&&)\s*/, '')
    .replace(/(?<=^|[\s=:'"(])(?:[\w.~$-]*\/)+([\w.@*-]+)/g, '$1')
    .trim()
/** What a call is about: the command with its paths cut to file names, the file, the pattern; '' for none. */
export const toolWhat = (tool: string, input: Record<string, unknown>): string => {
  const str = (k: string) => (typeof input[k] === 'string' ? (input[k] as string) : '')
  const base = (p: string) => p.split('/').filter(s => s !== '').pop() ?? p
  const firstLine = (t: string) => (t.split('\n')[0] ?? '').trim()
  const what = (() => {
    switch (tool) {
      case 'Bash':
        // The caller's own words read best; else the command, its `VAR=…` prefixes dropped, its paths cut to names.
        return firstLine(str('description')) || shortCommand(firstLine(str('command')))
      case 'Read': case 'Edit': case 'Write': case 'MultiEdit':
        return base(str('file_path'))
      case 'NotebookEdit':
        return base(str('notebook_path'))
      case 'Grep':
        return str('pattern') === '' ? '' : `«${str('pattern')}»${str('path') !== '' ? ` у ${base(str('path'))}` : ''}`
      case 'Glob':
        return str('pattern')
      case 'Skill':
        return [str('skill'), str('args')].filter(s => s !== '').join(' ')
      case 'Agent':
        return str('description')
      case 'WebFetch':
        return /^https?:\/\/([^/]+)/.exec(str('url'))?.[1] ?? ''
      case 'WebSearch':
        return str('query')
      default:
        return ''
    }
  })()
  return what.length <= WHAT_MAX ? what : `${what.slice(0, WHAT_MAX - 1).trimEnd()}…`
}

/** The tools a subagent used, most used first: `Read 5 · Bash 3`. */
export const toolTally = (kinds: Readonly<Record<string, number>>) =>
  Object.entries(kinds)
    .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    .map(([k, n]) => `${k} ${n}`)
    .join(' · ')
