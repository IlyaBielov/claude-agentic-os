import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register, RenderChildren } from 'claude-code'

import type { DiffBase, DiffFile, DiffSnapshot, Finding, GitState, SpecMark, TicketInfo } from '../types'
import type { BarCells } from './layout'
import { baseName, firstChangedLine, fit, isLarge, LARGE, layoutFiles, ratioBar, ROOT, sizeBar, step } from './layout'
import { gateOf, isPlanned, parseConflicts, parsePhase, parsePort, parsePr, parseServe, parseTamper, parseTitle, scopeTokens } from './ticket'

// The built-in /diff panel follows the session's cwd only. The ispeedtolead
// workspace root is not a git repo (the repos and ticket worktrees sit below
// it), so this pane follows whichever repo the last edited file lives in,
// subagent edits included.

const PANE = 'dev-diff'
const COMMAND = 'dev-diff'

const repoAtom = atom({ plugin: 'dev-diff', key: 'repo' } as const, '')
// The ticket the pane follows; '' for a plain repo. Set before its worktree exists
// (Research, Plan), when the card shows alone and the diff joins once Workspace makes it.
const keyAtom = atom({ plugin: 'dev-diff', key: 'ticket' } as const, '')
const baseAtom = atom({ plugin: 'dev-diff', key: 'base' } as const, 'head' as DiffBase)
// Until the person picks a base (b, /dev-diff head|main), an empty uncommitted diff shows the whole branch.
const baseChosenAtom = atom({ plugin: 'dev-diff', key: 'isBaseChosen' } as const, false)
const snapAtom = atom({ plugin: 'dev-diff', key: 'snapshot' } as const, null as DiffSnapshot | null)
// Set when the person closes the pane; nothing reopens it unasked until /dev-diff runs.
const offAtom = atom({ plugin: 'dev-diff', key: 'isOff' } as const, false)
const openAtom = atom({ plugin: 'dev-diff', key: 'isOpen' } as const, false)
const selectedAtom = atom({ plugin: 'dev-diff', key: 'selected' } as const, '')
const showAllAtom = atom({ plugin: 'dev-diff', key: 'showAll' } as const, null as boolean | null)
const showNoiseAtom = atom({ plugin: 'dev-diff', key: 'showNoise' } as const, false)
const collapsedAtom = atom({ plugin: 'dev-diff', key: 'collapsed' } as const, [] as string[])
const flaggedOnlyAtom = atom({ plugin: 'dev-diff', key: 'isFlaggedOnly' } as const, false)

const STATUS_COLOR = { M: 'yellow', A: 'green', D: 'red', '?': 'green' } as const
const STATUS_GLYPH = { M: 'M', A: 'A', D: 'D', '?': 'U' } as const
const STATUS_WORD = { M: 'modified', A: 'added', D: 'deleted', '?': 'untracked' } as const
const HOVER_BG = 'rgb(48,52,64)'
const BAR_CELLS = 5

const CODE_MAX = 9000
const UNTRACKED_MAX_FILES = 25
const UNTRACKED_MAX_CHARS = 200_000
const EDIT_TOOLS = new Set(['Edit', 'Write', 'NotebookEdit', 'MultiEdit'])

const git = async ($: EngineInterface, repo: string, args: string[]) => {
  const out = await $.process.run(['git', '-C', repo, ...args], { timeoutMs: 15_000 })
  return out.exitCode === 0 ? out.stdout : null
}

const dirOf = (path: string) => path.slice(0, Math.max(1, path.lastIndexOf('/')))

// Walks up from the file's directory (a Write may target a folder that does not
// exist yet) until git answers; null outside any repo.
export const findRepo = async ($: EngineInterface, file: string): Promise<string | null> => {
  if (!file.startsWith('/') || file.startsWith('/tmp/')) return null
  let dir = dirOf(file)
  for (let i = 0; i < 6 && dir.length > 1; i++) {
    const top = await git($, dir, ['rev-parse', '--show-toplevel'])
    if (top !== null) return top.trim()
    dir = dirOf(dir)
  }
  return null
}

// Keeps whole hunks up to `max` characters. When even the first hunk is too
// long it is cut at a line and its header recounted, so it still parses.
export const fitHunks = (raw: string, max: number): { text: string; isCut: boolean } => {
  // Code takes tab and newline as its only control characters (CRLF files, ANSI).
  const hunks = raw.replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, '')
  if (hunks.length <= max) return { text: hunks, isCut: false }
  const parts = hunks.split(/\n(?=@@ )/)
  let text = ''
  for (const part of parts) {
    if (text.length + part.length + 1 > max) {
      if (text !== '') return { text, isCut: true }
      return { text: cutHunk(part, max), isCut: true }
    }
    text = text === '' ? part : `${text}\n${part}`
  }
  return { text, isCut: false }
}

const cutHunk = (hunk: string, max: number) => {
  const [header = '', ...lines] = hunk.split('\n')
  const m = /^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@(.*)$/.exec(header)
  if (m === null) return hunk.slice(0, max)
  const kept: string[] = []
  let size = header.length
  let oldCount = 0
  let newCount = 0
  for (const line of lines) {
    if (size + line.length + 1 > max) break
    kept.push(line)
    size += line.length + 1
    if (line.startsWith('-')) oldCount++
    else if (line.startsWith('+')) newCount++
    else if (line.startsWith(' ')) { oldCount++; newCount++ }
  }
  return [`@@ -${m[1]},${oldCount} +${m[2]},${newCount} @@${m[3]}`, ...kept].join('\n')
}

// Splits `git diff` output into one entry per file.
export const parseDiff = (raw: string): DiffFile[] =>
  raw
    .split(/^diff --git /m)
    .filter(chunk => chunk.trim() !== '')
    .map(chunk => {
      const lines = chunk.split('\n')
      const plus = lines.find(l => l.startsWith('+++ '))
      const minus = lines.find(l => l.startsWith('--- '))
      const isDeleted = plus === '+++ /dev/null'
      const isAdded = minus === '--- /dev/null'
      const head = lines[0] ?? ''
      const fromHeader = / b\/(.+)$/.exec(head)?.[1] ?? head
      const path = (isDeleted ? minus?.slice(6) : plus?.slice(6)) ?? fromHeader
      const at = lines.findIndex(l => l.startsWith('@@ '))
      const body = at === -1 ? [] : lines.slice(at)
      const fitted = fitHunks(body.join('\n').replace(/\n+$/, ''), CODE_MAX)
      return {
        path,
        status: isDeleted ? 'D' : isAdded ? 'A' : 'M',
        added: body.filter(l => l.startsWith('+')).length,
        removed: body.filter(l => l.startsWith('-')).length,
        hunks: fitted.text,
        isBinary: lines.some(l => l.startsWith('Binary files ')),
        isCut: fitted.isCut,
      } satisfies DiffFile
    })

const untrackedFile = (path: string, text: string): DiffFile => {
  const lines = text.replace(/\n$/, '').split('\n')
  const isBinary = text.includes('\u0000')
  const fitted = fitHunks(
    [`@@ -0,0 +1,${lines.length} @@`, ...lines.map(l => `+${l}`)].join('\n'),
    CODE_MAX,
  )
  return {
    path,
    status: '?',
    added: isBinary ? 0 : lines.length,
    removed: 0,
    hunks: isBinary ? '' : fitted.text,
    isBinary,
    isCut: fitted.isCut,
  }
}

const snapshot = async ($: EngineInterface, repo: string, base: DiffBase): Promise<Omit<DiffSnapshot, 'ticket'>> => {
  const at = await $.clock.now()
  const branch = (await git($, repo, ['rev-parse', '--abbrev-ref', 'HEAD']))?.trim() ?? '?'
  const ref =
    base === 'main'
      ? (await git($, repo, ['merge-base', 'origin/main', 'HEAD']))?.trim()
      : 'HEAD'
  if (!ref) return { repo, branch, base, files: [], error: 'no merge-base with origin/main', at }

  const raw = await git($, repo, ['diff', ref, '--no-renames', '--no-color', '--no-ext-diff', '-U3'])
  if (raw === null) return { repo, branch, base, files: [], error: 'git diff failed', at }
  const files = parseDiff(raw)

  const others = (await git($, repo, ['ls-files', '--others', '--exclude-standard'])) ?? ''
  const fresh = others.split('\n').filter(p => p !== '')
  for (const path of fresh.slice(0, UNTRACKED_MAX_FILES)) {
    try {
      const text = await $.fs.read(`${repo}/${path}`)
      files.push(
        text.length > UNTRACKED_MAX_CHARS
          ? { path, status: '?', added: 0, removed: 0, hunks: '', isBinary: true, isCut: true }
          : untrackedFile(path, text),
      )
    } catch {
      files.push({ path, status: '?', added: 0, removed: 0, hunks: '', isBinary: true, isCut: false })
    }
  }
  const skipped = fresh.length - UNTRACKED_MAX_FILES
  return { repo, branch, base, files, error: skipped > 0 ? `+${skipped} untracked not shown` : '', at }
}

// The repo is gone (spec-sync / ticket-close removed the worktree): drop it and close the pane.
const forget = async ($: EngineInterface) => {
  await update($, repoAtom, () => '')
  await update($, keyAtom, () => '')
  await update($, snapAtom, () => null)
  await $.ui.close({ id: PANE }).catch(() => undefined)
}

const readOr = ($: EngineInterface, path: string) => $.fs.read(path).catch(() => null)

// <root>/.worktrees/[.merge/]<KEY> → the workspace root and the KEY; null for any other repo.
export const worktreeKey = (repo: string) => {
  const m = /^(.*)\/\.worktrees\/(?:\.merge\/)?([A-Z][A-Z0-9]+-\d+)$/.exec(repo)
  return m === null ? null : { root: m[1] ?? '', key: m[2] ?? '' }
}

// Phases where a merge into dev is close: the conflict check runs only there
// (or whenever the PR already reports a conflict).
const CONFLICT_PHASES = new Set(['review', 'ship', 'report-back', 'merge'])

// The tree as it stands, uncommitted work included, merged into origin/dev in a
// throwaway index: the worktree's own index and files are never touched. Prints
// merge-tree's answer, then `exit:<code>` (0 clean, 1 conflicts).
const CONFLICT_PROBE = `set -e
idx=$(mktemp); trap 'rm -f "$idx"' EXIT
export GIT_INDEX_FILE="$idx"
git -C "$1" rev-parse --verify -q "$2" >/dev/null
git -C "$1" read-tree HEAD
git -C "$1" add -A
c=$(git -C "$1" commit-tree "$(git -C "$1" write-tree)" -p HEAD -m dev-diff-probe)
set +e
git -C "$1" merge-tree --write-tree --name-only --no-messages "$2" "$c"
echo "exit:$?"`

const devConflicts = async ($: EngineInterface, repo: string) => {
  const out = await $.process.run(['sh', '-c', CONFLICT_PROBE, 'sh', repo, 'origin/dev'], { timeoutMs: 20_000 }).catch(() => null)
  return out === null ? null : parseConflicts(out.stdout)
}

// When origin/dev was last fetched: FETCH_HEAD in the repo's common git dir.
const fetchedAt = async ($: EngineInterface, repo: string) => {
  const dir = (await git($, repo, ['rev-parse', '--path-format=absolute', '--git-common-dir']))?.trim()
  if (!dir) return null
  return (await $.fs.stat(`${dir}/FETCH_HEAD`).catch(() => null))?.mtimeMs ?? null
}

const gitState = async ($: EngineInterface, repo: string, branch: string): Promise<GitState | null> => {
  const lr = (await git($, repo, ['rev-list', '--left-right', '--count', 'origin/main...HEAD']))?.trim().split(/\s+/)
  if (lr === undefined || lr.length !== 2) return null
  // origin/<branch>, not @{u}: a worktree branch may track origin/main.
  const remote = await git($, repo, ['rev-list', '--count', `refs/remotes/origin/${branch}..HEAD`])
  return { unpushed: remote === null ? null : Number(remote.trim()), behind: Number(lr[0]), ahead: Number(lr[1]) }
}

// The ticket around a worktree, from the same files the status line reads:
// work/<KEY>/ (ticket.md · state.md · plan.md · fix-list.md · scenarios.md ·
// specs.red/ · spec-tamper.md), .worktrees/.ports and the status line's PR cache.
// `repo` is null before the ticket has a worktree: the card only, no git.
const ticketInfo = async ($: EngineInterface, root: string, key: string, repo: string | null, branch: string, files: readonly DiffFile[]): Promise<TicketInfo> => {
  const work = `${root}/.claude/work/${key}`
  const cache = `${(await $.env.get('XDG_RUNTIME_DIR').catch(() => null)) || '/tmp'}/istl-cache`
  const [ticketMd, stateMd, planMd, fixMd, scenMd, tamperMd, verifyMd, reviewMd, ports, prCache, gh, jira, probes] = await Promise.all([
    readOr($, `${work}/ticket.md`),
    readOr($, `${work}/state.md`),
    readOr($, `${work}/plan.md`),
    readOr($, `${work}/fix-list.md`),
    readOr($, `${work}/scenarios.md`),
    readOr($, `${work}/spec-tamper.md`),
    readOr($, `${work}/verify.md`),
    readOr($, `${work}/review.md`),
    readOr($, `${root}/.worktrees/.ports`),
    readOr($, `${cache}/pr-status`),
    readOr($, `${cache}/gh-repo`),
    readOr($, `${cache}/jira-base`),
    readOr($, `${cache}/probes`),
  ])
  const tamper = parseTamper(tamperMd ?? '')
  const specs: SpecMark[] = []
  for (const f of files) {
    if (!/\.spec\.ts$/.test(f.path)) continue
    const frozen = await readOr($, `${work}/specs.red/files/${f.path}`)
    if (frozen === null) continue
    const now = f.status === 'D' || repo === null ? '' : await readOr($, `${repo}/${f.path}`)
    if (now === frozen) continue
    specs.push({
      path: f.path,
      ...(tamper.get(f.path) ?? { level: 'amber', word: 'CHANGED', note: 'differs from the frozen RED copy; spec-tamper.sh has not judged it yet' }),
    })
  }
  const phase = parsePhase(stateMd ?? '')
  const pr = parsePr(prCache ?? '', branch)
  const isNearMerge = repo !== null && (CONFLICT_PHASES.has(phase?.token ?? '') || pr?.mergeable === 'conflict')
  return {
    key,
    title: parseTitle(ticketMd ?? '', key),
    phase,
    port: parsePort(ports ?? '', key),
    pr,
    gh: (gh ?? '').trim(),
    jira: `${(jira ?? '').trim() || 'https://ispeedtolead.atlassian.net'}/browse/${key}`,
    scope: planMd === null ? null : scopeTokens(planMd, [fixMd ?? '', scenMd ?? '']),
    specs,
    ...gateOf(phase, { plan: planMd ?? '', fix: fixMd ?? '', verify: verifyMd ?? '', review: reviewMd ?? '' }),
    serve: parseServe(probes ?? '', key),
    git: repo === null ? null : await gitState($, repo, branch),
    conflicts: isNearMerge ? await devConflicts($, repo) : null,
    devFetchedAt: isNearMerge ? await fetchedAt($, repo) : null,
  }
}

const refresh = async ($: EngineInterface) => {
  let repo = await read($, repoAtom)
  // `?? ''`: state an older module left has no ticket atom.
  const key = (await read($, keyAtom)) ?? ''
  if (repo === '' && key !== '') {
    // Workspace may have made the worktree since: the diff joins the card.
    const made = await worktreeOf($, key)
    if (made === null) return ticketOnly($, key)
    repo = made
    await update($, repoAtom, () => made)
  }
  if (repo === '') return
  if ((await git($, repo, ['rev-parse', '--show-toplevel'])) === null) return forget($)
  const base = await read($, baseAtom)
  let snap = await snapshot($, repo, base)
  // Committed work and a clean tree: the branch is what there is to look at.
  if (base === 'head' && snap.files.length === 0 && !(await read($, baseChosenAtom))) {
    const whole = await snapshot($, repo, 'main')
    if (whole.files.length > 0) snap = whole
  }
  const at = worktreeKey(repo)
  const ticket = at === null ? null : await ticketInfo($, at.root, at.key, repo, snap.branch, snap.files)
  await update($, snapAtom, () => ({ ...snap, ticket }))
}

// The workspace root from wherever the session stands. A session started inside a
// worktree, or moved by a Bash `cd`, has a cwd below the root: /w/.worktrees/ISTL-7 → /w.
export const rootOf = (cwd: string) => /^(.*?)\/(?:\.worktrees|\.claude)(?:\/|$)/.exec(cwd)?.[1] ?? cwd

// rootOf, then up the tree to the dir that holds .claude/work (a cwd inside a main checkout).
const wsRoot = async ($: EngineInterface) => {
  const root = rootOf(await $.session.cwd())
  for (let d = root; d !== ''; d = d.slice(0, d.lastIndexOf('/'))) {
    if ((await $.fs.stat(`${d}/.claude/work`).catch(() => null)) !== null) return d
  }
  return root
}

// A ticket without a worktree yet: the card from work/<KEY>/, no files.
const ticketOnly = async ($: EngineInterface, key: string) => {
  const root = await wsRoot($)
  const ticket = await ticketInfo($, root, key, null, '', [])
  const at = await $.clock.now()
  await update($, snapAtom, () => ({ repo: '', branch: '', base: 'head' as DiffBase, files: [], error: '', at, ticket }))
}

// Bash runs in bursts (a phase script, a test run): one refresh after the burst settles.
let pending: { cancel: () => void } | null = null
const refreshSoon = ($: EngineInterface) => {
  if (pending !== null) return
  pending = $.clock.after(1500, () => {
    pending = null
    void refresh($)
  })
}

const KEY_RE = /\b([A-Z][A-Z0-9]+-\d+)\b/

// Every /dev-* command that names a ticket is work on it, from Research to
// spec-sync: the pane is the ticket's board, the diff is one part of it.
// /dev-exit only wraps the session up.
const QUIET = new Set(['exit'])

// Skill(dev-research, "https://…/browse/ISTL-7") → ISTL-7; null for any other skill or a KEY-less run.
export const phaseKey = (skill: string, args: string): string | null => {
  const phase = /^dev-([a-z0-9-]+)$/.exec(skill)?.[1]
  if (phase === undefined || QUIET.has(phase)) return null
  return KEY_RE.exec(args)?.[1] ?? null
}

// A typed `/dev-research ISTL-7` (raw, or in its <command-name> form) → ISTL-7.
// A prompt that merely mentions a KEY is a question, not work on it.
export const typedPhaseKey = (text: string): string | null => {
  const m = /(?:^|<command-name>)\/(dev-[a-z0-9-]+)/.exec(text.trimStart())
  return m?.[1] === undefined ? null : phaseKey(m[1], text.slice(m.index + m[0].length))
}

// A ticket KEY → its worktree's toplevel, or null when it has none.
const worktreeOf = async ($: EngineInterface, key: string) => {
  const root = await wsRoot($)
  return (await git($, `${root}/.worktrees/${key}`, ['rev-parse', '--show-toplevel']))?.trim() ?? null
}

// The tab says whose board it is: the KEY, else the repo.
const paneTitle = async ($: EngineInterface) => {
  const key = (await read($, keyAtom)) ?? ''
  const repo = await read($, repoAtom)
  return key !== '' ? key : repo !== '' ? label(repo) : 'Ticket'
}

const openPane = async ($: EngineInterface, isAsked: boolean) => {
  await update($, openAtom, () => true)
  // Opening an open id only retitles it, so a switch to another ticket renames the tab.
  const opening = $.ui.open({ id: PANE, title: await paneTitle($) })
  if (isAsked) await opening.catch(() => undefined)
  else void opening.catch(() => undefined)
}

// Points the pane at `repo` and opens it, unless the person closed it.
// `isAsked`: a prompt or command of the person's is behind it, so the pane
// seats at any width; unasked it waits for 144 columns.
const follow = async ($: EngineInterface, repo: string, isAsked: boolean) => {
  const isNew = (await read($, repoAtom)) !== repo
  await update($, repoAtom, () => repo)
  if (isNew) await resetView($)
  await update($, keyAtom, () => worktreeKey(repo)?.key ?? '')
  if (await read($, offAtom)) return
  await refresh($)
  if (isNew || !(await read($, openAtom))) await openPane($, isAsked)
}

const resetView = async ($: EngineInterface) => {
  await update($, selectedAtom, () => '')
  await update($, collapsedAtom, () => [])
  await update($, showAllAtom, () => null)
  await update($, baseChosenAtom, () => false)
  await update($, baseAtom, () => 'head')
  await update($, flaggedOnlyAtom, () => false)
}

// Points the pane at a ticket: its worktree when it has one, else the card alone.
const followKey = async ($: EngineInterface, key: string, isAsked: boolean) => {
  const repo = await worktreeOf($, key)
  if (repo !== null) return follow($, repo, isAsked)
  const isNew = (await read($, repoAtom)) !== '' || ((await read($, keyAtom)) ?? '') !== key
  await update($, repoAtom, () => '')
  await update($, keyAtom, () => key)
  if (isNew) {
    await update($, snapAtom, () => null)
    await resetView($)
  }
  if (await read($, offAtom)) return
  await refresh($)
  if (isNew || !(await read($, openAtom))) await openPane($, isAsked)
}

// Handlers read state afresh: a press may land after another redraw.
const openFile = async ($: EngineInterface, path: string) => {
  await update($, selectedAtom, () => path)
  await $.ui.scroll({ in: PANE, to: 'start' }).catch(() => undefined)
}

const closeFile = async ($: EngineInterface) => {
  const was = await read($, selectedAtom)
  await update($, selectedAtom, () => '')
  if (was !== '') await $.ui.scroll({ in: PANE, to: { key: `f:${was}` }, block: 'center' }).catch(() => undefined)
}

const stepFile = async ($: EngineInterface, d: number) => {
  const snap = await read($, snapAtom)
  if (snap === null) return
  const order = layoutFiles(snap.files).order
  const current = await read($, selectedAtom)
  await update($, selectedAtom, () => step(order, current, d))
  await $.ui.scroll({ in: PANE, to: 'start' }).catch(() => undefined)
}

const toggleDir = ($: EngineInterface, dir: string) =>
  update($, collapsedAtom, list => (list.includes(dir) ? list.filter(d => d !== dir) : [...list, dir]))

// Flips what is on screen, which may be the automatic whole-branch view.
const toggleBase = async ($: EngineInterface) => {
  const shown = (await read($, snapAtom))?.base ?? (await read($, baseAtom))
  await update($, baseAtom, () => (shown === 'head' ? 'main' : 'head'))
  await update($, baseChosenAtom, () => true)
  await refresh($)
}

// The Toolbox launcher hands the file to the running IDE and returns.
const openInIde = async ($: EngineInterface, repo: string, f: DiffFile, line?: number) => {
  const args = ['--line', String(line ?? firstChangedLine(f.hunks)), `${repo}/${f.path}`]
  const home = (await $.env.get('HOME')) ?? ''
  for (const bin of ['webstorm', `${home}/.local/share/JetBrains/Toolbox/scripts/webstorm`]) {
    const ran = await $.process.run([bin, ...args], { timeoutMs: 20_000 }).catch(() => null)
    if (ran !== null && ran.exitCode === 0) return
  }
  $.ui.toast('dev-diff: could not start the webstorm launcher')
}

const label = (repo: string) => {
  const wt = /\/\.worktrees\/(?:\.merge\/)?([^/]+)$/.exec(repo)
  return wt ? wt[1] : repo.slice(repo.lastIndexOf('/') + 1)
}

// 90 s → 1m · 5 h → 5h · 3 d → 3d
export const ago = (ms: number) => {
  const m = Math.max(0, Math.floor(ms / 60_000))
  return m < 60 ? `${m}m` : m < 1440 ? `${Math.floor(m / 60)}h` : `${Math.floor(m / 1440)}d`
}

type FlagKind = 'conflict' | 'outside' | 'red' | 'amber'
type Flag = { kind: FlagKind; text: string }
const FLAG_COLOR = { conflict: 'magenta', outside: 'yellow', red: 'red', amber: 'yellow' } as const
const FLAG_GLYPH = { conflict: '≠', outside: '▲', red: '✗', amber: '~' } as const

// The files the implement gate should look at: a touched RED spec (spec-tamper's
// verdict, or a plain change since the freeze), else a file the plan never names.
// Lockfiles and generated files are not drift.
export const flagFiles = (files: readonly DiffFile[], ticket: TicketInfo | null): Map<string, Flag> => {
  const out = new Map<string, Flag>()
  if (ticket === null) return out
  const noise = new Set(layoutFiles(files).noise.map(f => f.path))
  const specs = new Map(ticket.specs.map(s => [s.path, s]))
  const conflicts = new Set(ticket.conflicts ?? [])
  for (const f of files) {
    const spec = specs.get(f.path)
    if (conflicts.has(f.path)) {
      out.set(f.path, { kind: 'conflict', text: 'conflicts with origin/dev: /dev-merge will stop on this file' })
    } else if (spec !== undefined && spec.level !== 'ok') {
      const why = spec.note !== '' ? ` — ${spec.note}` : ''
      out.set(f.path, { kind: spec.level, text: `RED spec ${spec.word} vs its frozen copy${why}` })
    } else if (ticket.scope !== null && !noise.has(f.path) && !isPlanned(f.path, ticket.scope)) {
      out.set(f.path, { kind: 'outside', text: 'not named in plan.md (scope · steps), fix-list.md or the spec map' })
    }
  }
  return out
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: COMMAND,
      description:
        'Diff pane for a ticket worktree or repo: /dev-diff [KEY|path|main|head|off]',
    })
    // A new session starts empty: nothing opens until a /dev-* command names a
    // ticket, an edit or /dev-diff names a repo. Only a hot reload finds one here:
    // the snapshot is rebuilt (one an older version of this module kept lacks
    // newer fields) and the pane goes back unless the person closed it.
    const isFollowing = (await read($, repoAtom)) !== '' || ((await read($, keyAtom)) ?? '') !== ''
    if (isFollowing && !(await read($, offAtom))) {
      await refresh($)
      await openPane($, false)
    }
    return next(e)
  })

  // A typed /dev-<phase> KEY (/dev-research, /dev-implement, …) switches the pane to that ticket.
  on('prompt.submit', async ($, e, next) => {
    const key = typedPhaseKey(e.text)
    if (key !== null) await followKey($, key, true)
    return next(e)
  })

  on('ui.close', async ($, e, next) => {
    if (e.id === PANE) {
      await update($, openAtom, () => false)
      if (e.origin.kind === 'person') await update($, offAtom, () => true)
    }
    return next(e)
  })

  on('command.run', { command: COMMAND }, async ($, e) => {
    const arg = e.args.trim()
    if (arg === 'off') {
      await update($, offAtom, () => true)
      await $.ui.close({ id: PANE })
      return { text: 'Diff pane closed; /dev-diff brings it back.' }
    }
    await update($, offAtom, () => false)
    if (arg === 'main' || arg === 'head') {
      await update($, baseAtom, () => arg)
      await update($, baseChosenAtom, () => true)
    } else if (/^[A-Z][A-Z0-9]+-\d+$/.test(arg)) {
      // A ticket with no worktree yet still has its card.
      const root = await wsRoot($)
      const top = await git($, `${root}/.worktrees/${arg}`, ['rev-parse', '--show-toplevel'])
      await update($, repoAtom, () => top?.trim() ?? '')
      await update($, keyAtom, () => arg)
    } else if (arg !== '') {
      const root = await $.session.cwd()
      const target = arg.startsWith('/') ? arg : `${root}/${arg}`
      const top = await git($, target, ['rev-parse', '--show-toplevel'])
      if (top === null) return { text: `Not a git repo: ${target}` }
      await update($, repoAtom, () => top.trim())
      await update($, keyAtom, () => worktreeKey(top.trim())?.key ?? '')
    }
    const isFollowing = () => Promise.all([read($, repoAtom), read($, keyAtom)]).then(([r, k]) => r !== '' || (k ?? '') !== '')
    if (!(await isFollowing())) {
      return { text: 'No repo yet: edit a file in one, or /dev-diff <KEY|path>.' }
    }
    await refresh($)
    if (!(await isFollowing())) return { text: 'That worktree is gone.' }
    await openPane($, true)
    const repo = await read($, repoAtom)
    if (repo === '') return { text: `Ticket pane: ${await read($, keyAtom)}, no worktree yet.` }
    const shown = (await read($, snapAtom))?.base ?? (await read($, baseAtom))
    return { text: `Diff pane: ${label(repo)} vs ${shown}.` }
  })

  on('tool.call', async ($, e, next) => {
    const result = await next(e)
    const tool = String(e.tool)
    if (EDIT_TOOLS.has(tool)) {
      const input = e as unknown as { file_path?: string; notebook_path?: string }
      const file = input.file_path ?? input.notebook_path
      const repo = file === undefined ? null : await findRepo($, file)
      if (repo !== null) await follow($, repo, false)
    } else if (tool === 'Skill') {
      // A phase launched from a selector pick: Skill(dev-implement, "ISTL-7700").
      const input = e as unknown as { skill?: string; args?: string }
      const key = phaseKey(input.skill ?? '', input.args ?? '')
      if (key !== null) await followKey($, key, false)
    } else if (tool === 'Bash' && (await read($, openAtom))) {
      refreshSoon($)
    }
    return result
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Button, Code, Link } = $.ui.resolve(e)
    const repo = await read($, repoAtom)
    const snap = await read($, snapAtom)
    const selected = await read($, selectedAtom)
    const showAll = await read($, showAllAtom)
    const showNoise = await read($, showNoiseAtom)
    const collapsed = await read($, collapsedAtom)
    const isFlaggedOnly = await read($, flaggedOnlyAtom)
    const width = Math.max(40, e.props.bodyColumns)

    if (snap === null || (repo === '' && (snap.ticket ?? null) === null)) {
      return (
        <Box flexDirection="column" paddingX={1}>
          <Text bold>Nothing to diff yet</Text>
          <Text dimColor>Edit a file in a repo, or type /dev-diff KEY to pick a ticket worktree.</Text>
        </Box>
      )
    }

    const base = snap.base
    // A snapshot kept from before a reload may predate the ticket field.
    const ticket = snap.ticket ?? null
    const flags = flagFiles(snap.files, ticket)
    const flagCount = { conflict: 0, outside: 0, red: 0, amber: 0 }
    for (const flag of flags.values()) flagCount[flag.kind]++
    const isFiltered = isFlaggedOnly && flags.size > 0
    // Findings by diff path; one naming a file the diff does not touch is counted apart.
    const findingsOf = new Map<string, Finding[]>()
    let findingsElsewhere = 0
    for (const finding of ticket?.findings ?? []) {
      const f = snap.files.find(one => one.path === finding.path || one.path.endsWith(`/${finding.path}`))
      if (f === undefined) { findingsElsewhere++; continue }
      findingsOf.set(f.path, [...(findingsOf.get(f.path) ?? []), finding])
    }
    const findingWidth = findingsOf.size > 0 ? 4 : 0
    const lay = layoutFiles(isFiltered ? snap.files.filter(f => flags.has(f.path)) : snap.files)
    const counts = { M: 0, A: 0, D: 0, '?': 0 }
    for (const f of snap.files) counts[f.status]++
    const added = snap.files.reduce((n, f) => n + f.added, 0)
    const removed = snap.files.reduce((n, f) => n + f.removed, 0)
    const isAllOpen = showAll ?? (snap.files.length <= 8 && !snap.files.some(isLarge))

    // One column width for every row's numbers, so they line up.
    const addWidth = Math.max(2, ...snap.files.map(f => String(f.added).length + 1))
    const delWidth = Math.max(2, ...snap.files.map(f => String(f.removed).length + 1))
    const statsWidth = addWidth + 1 + delWidth + 1 + BAR_CELLS

    const bar = (cells: BarCells, glyph = '━') => (
      <Text>
        <Text color="green">{glyph.repeat(cells.add)}</Text>
        <Text color="red">{glyph.repeat(cells.del)}</Text>
        <Text dimColor>{'─'.repeat(cells.empty)}</Text>
      </Text>
    )

    const stats = (f: DiffFile) =>
      f.isBinary && f.added === 0 && f.removed === 0 ? (
        <Text dimColor>{'binary'.padStart(statsWidth)}</Text>
      ) : (
        <Text>
          <Text color="green" dimColor={f.added === 0}>{`+${f.added}`.padStart(addWidth)}</Text>{' '}
          <Text color="red" dimColor={f.removed === 0}>{`−${f.removed}`.padStart(delWidth)}</Text>{' '}
          {bar(sizeBar(f.added, f.removed, BAR_CELLS))}
        </Text>
      )

    const rule = <Text dimColor>{'─'.repeat(width)}</Text>

    // Hover needs a keyed Box around the Button: the Box is what the pointer is over.
    // Every target is a padded chip that lights up as a whole, with clear space
    // around it, so a click lands on the thing that lit up and nowhere else.
    const action = (key: string, text: string, onPress: () => unknown, hotkey?: string) => (
      <Box key={`act:${key}`} paddingX={1} hover={{ backgroundColor: HOVER_BG }}>
        <Button key={key} plain {...(hotkey !== undefined ? { hotkey } : {})} label={text} hover={{ bold: true, color: 'cyan' }} onPress={onPress} />
      </Box>
    )

    const chip = (key: string, href: string, text: RenderChildren, dot?: RenderChildren) => (
      <Box key={`link:${key}`} paddingX={1} hover={{ backgroundColor: HOVER_BG }}>
        <Link href={href}>
          {dot ?? <Text color="cyan">↗ </Text>}
          {text}
        </Link>
      </Box>
    )

    // The serve as the status line probed it: green listening, amber starting, grey stopped.
    const serveDot = (state: 'up' | 'boot' | 'down' | null) =>
      state === null ? undefined : <Text color={state === 'up' ? 'green' : state === 'boot' ? 'yellow' : undefined} dimColor={state === 'down'}>● </Text>

    const diffBody = (f: DiffFile) =>
      f.isBinary || f.hunks === '' ? (
        <Text dimColor>{f.isBinary ? '  binary or too large to show' : '  no textual change'}</Text>
      ) : (
        <Box flexDirection="column">
          <Code source={f.hunks} format="diff" path={f.path} />
          {f.isCut ? (
            <Text dimColor>  … cut to the first {CODE_MAX} characters, the rest is in the IDE</Text>
          ) : null}
        </Box>
      )

    const pr = ticket?.pr ?? null
    const phase =
      ticket === null ? null : ticket.phase === null ? (
        <Text dimColor>no state.md yet</Text>
      ) : (
        <Text bold={ticket.phase.isGate} color={ticket.phase.isGate ? 'yellow' : undefined}>
          {ticket.phase.label}
          <Text dimColor={!ticket.phase.isGate}>{ticket.phase.step <= 10 ? ` ${ticket.phase.step}/10` : ''}</Text>
          {ticket.phase.isGate ? '  🔒 waits on you' : ''}
        </Text>
      )

    // Serve · PR · Jira: the only links, on their own row, never beside plain text.
    const links =
      ticket === null ? null : (
        <Box flexDirection="row" flexWrap="wrap" columnGap={2} marginTop={1}>
          {ticket.port !== null
            ? chip(
                'serve',
                `http://localhost:${ticket.port}`,
                <Text color="cyan" dimColor={ticket.serve === 'down'}>
                  localhost:{ticket.port}
                  {ticket.serve === 'down' ? ' stopped' : ticket.serve === 'boot' ? ' starting' : ''}
                </Text>,
                serveDot(ticket.serve ?? null),
              )
            : null}
          {pr !== null && ticket.gh !== '' ? (
            chip(
              'pr',
              `${ticket.gh}/pull/${pr.num}`,
              <Text>
                <Text color="cyan">PR #{pr.num}</Text>
                <Text dimColor> {pr.state}</Text>
                {pr.ci === 'fail' ? <Text color="red"> ✗ CI</Text> : pr.ci === 'pending' ? <Text color="yellow"> • CI</Text> : null}
                {pr.mergeable === 'conflict' ? <Text color="yellow"> conflict</Text> : null}
              </Text>,
            )
          ) : null}
          {chip('jira', ticket.jira, <Text color="cyan">Jira</Text>)}
        </Box>
      )

    // What the implement gate judges: is every file in the plan, is every RED spec as frozen?
    const scopeLine =
      ticket === null || (ticket.scope === null && ticket.specs.length === 0) ? null : flagCount.outside + flagCount.red + flagCount.amber === 0 ? (
        <Text color="green" dimColor>
          ✓ every file is in the plan{ticket.specs.length > 0 ? ' · RED specs only grew' : ''}
        </Text>
      ) : (
        <Text>
          {[
            flagCount.outside > 0 ? <Text color="yellow">▲ {flagCount.outside} outside the plan</Text> : null,
            flagCount.red > 0 ? <Text color="red">✗ {flagCount.red} RED {flagCount.red === 1 ? 'spec' : 'specs'} rewritten</Text> : null,
            flagCount.amber > 0 ? <Text color="yellow">~ {flagCount.amber} RED {flagCount.amber === 1 ? 'spec' : 'specs'} changed</Text> : null,
          ]
            .filter(x => x !== null)
            .flatMap((x, i) => (i === 0 ? [x] : [<Text>{'    '}</Text>, x]))}
          {ticket.scope === null ? <Text dimColor> · no plan.md</Text> : null}
        </Text>
      )

    const baseWord = <Text dimColor>{base === 'head' ? 'uncommitted' : 'whole branch'}</Text>

    // Where the branch stands against origin: unpushed commits, and main moving on (a rebase before the push).
    const gs = ticket?.git ?? null
    const gitWords =
      gs === null ? null : (
        <Text wrap="truncate-end">
          {gs.unpushed === null ? (
            gs.ahead > 0 ? <Text color="yellow">{gs.ahead} not on origin</Text> : <Text dimColor>not on origin</Text>
          ) : gs.unpushed > 0 ? (
            <Text color="yellow">{gs.unpushed} unpushed</Text>
          ) : (
            <Text dimColor>pushed</Text>
          )}
          {gs.behind > 0 ? <Text color="yellow">{`  ·  main +${gs.behind}`}</Text> : null}
        </Text>
      )
    const identity =
      ticket === null ? (
        <Box flexDirection="column" borderStyle="round" borderColor="gray" paddingX={1}>
          <Box flexDirection="row" justifyContent="space-between">
            <Text bold color="cyan">{label(repo)}</Text>
            {baseWord}
          </Box>
          <Text dimColor wrap="truncate-middle">{snap.branch}</Text>
        </Box>
      ) : (
        // Three rows: who and where on the board · what · which branch.
        <Box flexDirection="column" borderStyle="round" borderColor={ticket.phase?.isGate ? 'yellow' : 'gray'} paddingX={1}>
          <Box flexDirection="row" justifyContent="space-between">
            <Text wrap="truncate-end">
              <Text bold color="cyan">{ticket.key}</Text>
              <Text dimColor>  ·  </Text>
              {phase}
            </Text>
            {snap.repo !== '' ? baseWord : null}
          </Box>
          {ticket.title !== '' ? <Text wrap="wrap">{ticket.title}</Text> : null}
          {snap.repo === '' ? (
            <Text dimColor>no worktree yet</Text>
          ) : (
            <Box flexDirection="row" justifyContent="space-between" columnGap={2}>
              <Text dimColor wrap="truncate-middle">{snap.branch}</Text>
              {gitWords}
            </Box>
          )}
        </Box>
      )

    // Near the merge: does the work, uncommitted included, merge cleanly into origin/dev?
    const conflicts = ticket?.conflicts ?? null
    const conflictsElsewhere = (conflicts ?? []).filter(c => !snap.files.some(f => f.path === c)).length
    const fetched = ticket?.devFetchedAt ?? null
    const conflictLine =
      conflicts === null ? null : (
        <Text wrap="truncate-end">
          {conflicts.length === 0 ? (
            <Text color="green" dimColor>✓ merges cleanly into dev</Text>
          ) : (
            <Text color="magenta">≠ {conflicts.length} {conflicts.length === 1 ? 'file conflicts' : 'files conflict'} with dev</Text>
          )}
          {conflictsElsewhere > 0 ? <Text dimColor>  (+{conflictsElsewhere} outside the diff)</Text> : null}
          {fetched !== null ? <Text dimColor>{`  ·  origin/dev fetched ${ago(snap.at - fetched)} ago`}</Text> : null}
        </Text>
      )

    const GATE_COLOR = { ok: 'green', amber: 'yellow', red: 'red', dim: undefined } as const
    // What this phase's gate is deciding: open questions · the fix round · the verify verdict · review counts.
    const gateLine =
      // `?? []`: a snapshot kept from an older module across a reload has no gate yet.
      (ticket?.gate ?? []).length === 0 ? null : (
        <Text wrap="truncate-end">
          <Text color="cyan">◆ </Text>
          {(ticket?.gate ?? [])
            .map((part, i) => (
              <Text key={`g:${i}`} color={GATE_COLOR[part.level]} dimColor={part.level === 'dim'}>
                {part.text}
              </Text>
            ))
            .flatMap((x, i) => (i === 0 ? [x] : [<Text dimColor> · </Text>, x]))}
          {findingsElsewhere > 0 ? <Text dimColor>  (+{findingsElsewhere} on files outside the diff)</Text> : null}
        </Text>
      )

    // Before Workspace there is no code yet: the card, the gate and where the diff will come from.
    if (snap.repo === '' && ticket !== null) {
      return (
        <Box flexDirection="column">
          {identity}
          {links}
          <Box flexDirection="column" paddingX={1} marginTop={1}>
            {gateLine}
            <Text dimColor>The diff joins here once /dev-workspace {ticket.key} makes the worktree.</Text>
          </Box>
          <Box flexDirection="row" marginTop={1}>
            {action('refresh', 'refresh', () => refresh($), 'r')}
          </Box>
        </Box>
      )
    }

    const summary = (
      <Box flexDirection="column" paddingX={1} marginTop={1}>
        {gateLine}
        <Text>
          <Text bold>{snap.files.length} {snap.files.length === 1 ? 'file' : 'files'}</Text>
          {'   '}
          <Text color="green">+{added}</Text> <Text color="red">−{removed}</Text>
          {'   '}
          {bar(ratioBar(added, removed, Math.min(24, Math.max(8, width - 40))), '▬')}
        </Text>
        <Text dimColor>
          {[
            counts.M > 0 ? `${counts.M} changed` : '',
            counts.A + counts['?'] > 0 ? `${counts.A + counts['?']} new` : '',
            counts.D > 0 ? `${counts.D} deleted` : '',
          ]
            .filter(s => s !== '')
            .join(' · ') || 'clean'}
          {snap.error !== '' ? ` · ${snap.error}` : ''}
        </Text>
        {scopeLine}
        {conflictLine}
      </Box>
    )

    const card = (
      <Box flexDirection="column">
        {identity}
        {links}
        {summary}
      </Box>
    )

    const toolbar = (extra: RenderChildren) => (
      <Box flexDirection="column" marginTop={1}>
        <Box flexDirection="row" flexWrap="wrap" columnGap={2}>
          {action('base', base === 'head' ? 'vs HEAD' : 'vs main', () => toggleBase($), 'b')}
          {action('refresh', 'refresh', () => refresh($), 'r')}
          {extra}
        </Box>
        {rule}
      </Box>
    )

    // A whole row is one hit target: the label is padded across the gap up to the numbers.
    // A ticket with a plan or frozen specs gets a mark column: ▲ outside the plan, ✗ / ~ RED spec touched.
    const markWidth = ticket !== null && (ticket.scope !== null || ticket.specs.length > 0) ? 2 : 0
    const mark = (f: DiffFile) => {
      if (markWidth === 0) return null
      const flag = flags.get(f.path)
      return flag === undefined ? <Text>{'  '}</Text> : <Text bold color={FLAG_COLOR[flag.kind]}>{FLAG_GLYPH[flag.kind]} </Text>
    }

    const fileRow = (f: DiffFile, indent: number, name: string) => {
      const room = Math.max(8, width - indent - 2 - markWidth - findingWidth - 1 - statsWidth - 1)
      const mine = findingsOf.get(f.path) ?? []
      return (
        <Box key={`row:${f.path}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }}>
          <Text>{' '.repeat(indent)}</Text>
          {mark(f)}
          <Text bold color={STATUS_COLOR[f.status]}>{STATUS_GLYPH[f.status]} </Text>
          <Button
            key={`f:${f.path}`}
            plain
            dimColor={f.status === 'D'}
            label={fit(name, room).padEnd(room)}
            hover={{ bold: true }}
            onPress={() => openFile($, f.path)}
          />
          {findingWidth > 0 ? (
            mine.length > 0 ? (
              <Text bold color={mine.some(x => x.level === 'red') ? 'red' : 'yellow'}>{` ●${mine.length}`.padEnd(findingWidth)}</Text>
            ) : (
              <Text>{' '.repeat(findingWidth)}</Text>
            )
          ) : null}
          <Text> </Text>
          {stats(f)}
        </Box>
      )
    }

    const groupRow = (key: string, text: string, files: readonly DiffFile[], isOpen: boolean, onPress: () => unknown, hotkey?: string) => {
      const a = files.reduce((n, f) => n + f.added, 0)
      const r = files.reduce((n, f) => n + f.removed, 0)
      const tail = `${files.length}  +${a} −${r}`
      const room = Math.max(8, width - 2 - tail.length - 1)
      return (
        <Box key={`grp:${key}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }}>
          <Text color="cyan">{isOpen ? '▾ ' : '▸ '}</Text>
          <Button
            key={key}
            plain
            {...(hotkey !== undefined ? { hotkey } : {})}
            label={fit(text, room).padEnd(room)}
            hover={{ bold: true }}
            onPress={onPress}
          />
          <Text dimColor> {tail}</Text>
        </Box>
      )
    }

    const open = snap.files.find(f => f.path === selected)
    if (open !== undefined) {
      const at = lay.order.indexOf(open.path) + 1
      const cut = open.path.lastIndexOf('/') + 1
      const nav = (suffix: string, withKeys: boolean) => (
        <Box flexDirection="row" flexWrap="wrap" columnGap={2} marginTop={1}>
          {action(`list${suffix}`, '← list', () => closeFile($), withKeys ? 'l' : undefined)}
          {action(`prev${suffix}`, '‹ prev', () => stepFile($, -1), withKeys ? 'p' : undefined)}
          {action(`next${suffix}`, 'next ›', () => stepFile($, 1), withKeys ? 'n' : undefined)}
          <Text dimColor>
            {at} of {lay.order.length}
          </Text>
        </Box>
      )
      return (
        <Box flexDirection="column">
          {card}
          {nav('', true)}
          <Box flexDirection="column" borderStyle="round" borderColor={STATUS_COLOR[open.status]} paddingX={1} marginTop={1}>
            <Text wrap="truncate-start">
              <Text dimColor>{open.path.slice(0, cut)}</Text>
              <Text bold>{open.path.slice(cut)}</Text>
            </Text>
            <Box flexDirection="row" justifyContent="space-between">
              <Text>
                <Text bold color={STATUS_COLOR[open.status]}>{STATUS_WORD[open.status]}</Text>
                {'  '}
                {stats(open)}
              </Text>
              {action('ide', 'open in WebStorm', () => openInIde($, repo, open), 'o')}
            </Box>
            {(findingsOf.get(open.path) ?? []).length > 0 ? (
              <Box flexDirection="column" marginTop={1}>
                <Text dimColor>{ticket?.findingsFrom}</Text>
                {(findingsOf.get(open.path) ?? []).map((x, i) => (
                  <Box key={`fd:${i}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }}>
                    <Text bold color={x.level === 'red' ? 'red' : x.level === 'amber' ? 'yellow' : undefined} dimColor={x.level === 'dim'}>● </Text>
                    {x.line !== null ? (
                      <Button key={`fl:${i}`} plain label={`:${x.line}`.padEnd(6)} hover={{ bold: true, color: 'cyan' }} onPress={() => openInIde($, repo, open, x.line ?? undefined)} />
                    ) : (
                      <Text>{'      '}</Text>
                    )}
                    <Text wrap="wrap">{x.text}</Text>
                  </Box>
                ))}
              </Box>
            ) : null}
            {flags.has(open.path) ? (
              <Text color={FLAG_COLOR[flags.get(open.path)?.kind ?? 'outside']} wrap="wrap">
                {FLAG_GLYPH[flags.get(open.path)?.kind ?? 'outside']} {flags.get(open.path)?.text}
              </Text>
            ) : null}
          </Box>
          {diffBody(open)}
          {rule}
          {nav('-end', false)}
        </Box>
      )
    }

    return (
      <Box flexDirection="column">
        {card}
        {toolbar([
          action('all', isAllOpen ? 'list only' : 'all diffs', () => update($, showAllAtom, () => !isAllOpen), 'a'),
          flags.size > 0
            ? action('flagged', isFiltered ? 'all files' : `flagged only (${flags.size})`, () => update($, flaggedOnlyAtom, v => !v), 'f')
            : null,
        ])}
        {lay.prefix !== '' ? <Text dimColor wrap="truncate-start">  {lay.prefix}</Text> : null}
        {lay.groups.map((g, i) => {
          // A blank row between groups: a folder row never touches the last file above it.
          if (g.dir === '') return <Box flexDirection="column" marginTop={i === 0 ? 0 : 1}>{g.files.map(f => fileRow(f, 2, baseName(f.path)))}</Box>
          const isOpen = !collapsed.includes(g.dir)
          return (
            <Box flexDirection="column" marginTop={i === 0 ? 0 : 1}>
              {groupRow(`d:${g.dir}`, g.dir === ROOT ? '/ repo root' : `${g.dir}/`, g.files, isOpen, () => toggleDir($, g.dir))}
              {isOpen ? g.files.map(f => fileRow(f, 4, baseName(f.path))) : null}
            </Box>
          )
        })}
        {lay.noise.length > 0 ? (
          <Box flexDirection="column" marginTop={1}>
            {groupRow('noise', 'lock & generated', lay.noise, showNoise, () => update($, showNoiseAtom, v => !v), 'g')}
            {showNoise ? lay.noise.map(f => fileRow(f, 4, f.path)) : null}
          </Box>
        ) : null}
        {isFiltered ? <Text dimColor>  showing {flags.size} flagged of {snap.files.length} · f shows all</Text> : null}
        {snap.files.length === 0 ? (
          <Text dimColor>  No changes {base === 'head' ? 'since the last commit' : 'against origin/main'}.</Text>
        ) : null}
        {isAllOpen
          ? lay.order.map(path => {
              const f = snap.files.find(one => one.path === path)
              if (f === undefined) return null
              return (
                <Box flexDirection="column" marginTop={1}>
                  {rule}
                  <Box key={`hrow:${f.path}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }}>
                    <Text bold color={STATUS_COLOR[f.status]}>{STATUS_GLYPH[f.status]} </Text>
                    <Button key={`h:${f.path}`} plain label={f.path} hover={{ bold: true }} onPress={() => openFile($, f.path)} />
                  </Box>
                  {diffBody(f)}
                </Box>
              )
            })
          : null}
        <Text> </Text>
        <Text dimColor>
          {'  '}click a file or folder · n p step through files · ctrl+x tab puts the keys here
          {snap.files.some(isLarge) ? ` · ${LARGE}+ lines changed fills the whole bar` : ''}
        </Text>
      </Box>
    )
  })
}
