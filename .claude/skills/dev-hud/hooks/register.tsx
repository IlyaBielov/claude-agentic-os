import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register, RenderChildren } from 'claude-code'

import type { AgentRun, DiffBase, DiffFile, DiffSnapshot, Finding, GitState, HistoryInfo, Note, NoteLevel, NoteMode, Run, RunProgress, RunState, SpecMark, Tick, TicketInfo, Waiting } from '../types'
import type { Cells } from './activity'
import { stageWord, uk } from './words'
import { bounce, checkStage, checkSummary, clock, doneBar, estimate, fractionBar, isAbandoned, isRealRun, NO_PROGRESS, parsePlaywright, parseTaskNotification, parseVitest, quietLevel, runsOfCommand, since, spinner, taskOutputOf, toolName, toolTally, toolWhat, verdictOf, visibleRuns } from './activity'
import type { BarCells } from './layout'
import { baseName, firstChangedLine, fit, isLarge, LARGE, layoutFiles, ratioBar, ROOT, sizeBar, step } from './layout'
import { acLint, criteria, signOf as markOf } from './criteria'
import { historySummary, openReturns, parseHistory, returnDot, returnNote, roundLine, sourceWord } from './history'
import type { NoteBody } from './notify'
import { AGENT_SILENT_MS, channels, DOT, FEED_KEPT, gateNote, hungAgentNote, hungRunNote, IDLE_NOTE, MODE_WORD, parseMode, permissionNote, questionLine, REMIND_MS, REPEAT_MS, runNote, toastText, waitLine } from './notify'
import { aboutOf, batches, isStaleKey, MODEL, parseReply, requestOf, scenarioContext, storeKey, SYSTEM, ticketItems, VERSION } from './translate'
import { gateOf, isPlanned, parseConflicts, parsePhase, parsePort, parsePr, parseServe, parseTamper, parseTitle, scopeTokens } from './ticket'

// The built-in /diff panel follows the session's cwd only. The ispeedtolead
// workspace root is the Agentic OS repo, with the product repos and ticket
// worktrees below it, so this pane follows whichever repo the last edited file
// lives in, subagent edits included. A ticket's artifacts (work/<KEY>/) sit in
// the root repo but belong to the ticket, and an ignored file is no diff at all.

const PANE = 'dev-hud'
const COMMAND = 'dev-hud'

const repoAtom = atom({ plugin: 'dev-hud', key: 'repo' } as const, '')
// The ticket the pane follows; '' for a plain repo. Set before its worktree exists
// (Research, Plan), when the card shows alone and the diff joins once Workspace makes it.
const keyAtom = atom({ plugin: 'dev-hud', key: 'ticket' } as const, '')
// The ticket this session works on (its last /dev-<phase> KEY, /dev-hud KEY, or an edit in its
// worktree or work/<KEY>/); '' for none. null until known: a module older than it kept none.
const sessionKeyAtom = atom({ plugin: 'dev-hud', key: 'sessionTicket' } as const, null as string | null)
// /dev-hud <path> picked that repo: neither a reload nor a bare /dev-hud takes the pane back to the ticket.
const repoChosenAtom = atom({ plugin: 'dev-hud', key: 'isRepoChosen' } as const, false)
const baseAtom = atom({ plugin: 'dev-hud', key: 'base' } as const, 'head' as DiffBase)
// Until the person picks a base (b, /dev-hud head|main), an empty uncommitted diff shows the whole branch.
const baseChosenAtom = atom({ plugin: 'dev-hud', key: 'isBaseChosen' } as const, false)
const snapAtom = atom({ plugin: 'dev-hud', key: 'snapshot' } as const, null as DiffSnapshot | null)
// Set when the person closes the pane; nothing reopens it unasked until /dev-hud runs.
const offAtom = atom({ plugin: 'dev-hud', key: 'isOff' } as const, false)
const openAtom = atom({ plugin: 'dev-hud', key: 'isOpen' } as const, false)
const selectedAtom = atom({ plugin: 'dev-hud', key: 'selected' } as const, '')
const showAllAtom = atom({ plugin: 'dev-hud', key: 'showAll' } as const, null as boolean | null)
const showNoiseAtom = atom({ plugin: 'dev-hud', key: 'showNoise' } as const, false)
const collapsedAtom = atom({ plugin: 'dev-hud', key: 'collapsed' } as const, [] as string[])
const flaggedOnlyAtom = atom({ plugin: 'dev-hud', key: 'isFlaggedOnly' } as const, false)
const runsAtom = atom({ plugin: 'dev-hud', key: 'runs' } as const, [] as Run[])
const agentsAtom = atom({ plugin: 'dev-hud', key: 'agents' } as const, [] as AgentRun[])
// Criteria the person opened, and the list folded to its header.
const openAcsAtom = atom({ plugin: 'dev-hud', key: 'openAcs' } as const, [] as number[])
const acFoldedAtom = atom({ plugin: 'dev-hud', key: 'isAcFolded' } as const, false)
// Criteria sections folded to their header ('ticket' · 'own' · 'user'), and the extra scenarios opened.
const acGroupsFoldedAtom = atom({ plugin: 'dev-hud', key: 'acGroupsFolded' } as const, [] as string[])
const openExtrasAtom = atom({ plugin: 'dev-hud', key: 'openExtras' } as const, [] as string[])
// The card's and the criteria's English texts in Ukrainian (kept in $.store across sessions; the
// key carries the prompt's version, so a reload after a better prompt starts afresh);
// whether a translation is on its way; whether the person asked for the original (e).
const ukAtom = atom({ plugin: 'dev-hud', key: 'uk2' } as const, {} as Record<string, string>)
const ukBusyAtom = atom({ plugin: 'dev-hud', key: 'isUkBusy' } as const, false)
const originalAtom = atom({ plugin: 'dev-hud', key: 'isOriginal' } as const, false)
// The «Події» feed, the person's notify mode (kept in $.store across sessions), the question Claude waits on.
const notesAtom = atom({ plugin: 'dev-hud', key: 'notes' } as const, [] as Note[])
// The feed is folded to one line (the latest event) until the person opens it (v).
const feedOpenAtom = atom({ plugin: 'dev-hud', key: 'isFeedOpen' } as const, false)
// The test runs are folded to one line (the newest run) until the person opens them (t).
const testsOpenAtom = atom({ plugin: 'dev-hud', key: 'isTestsOpen' } as const, false)
// The subagents are folded to one line (the one to look at) until the person opens them (w).
const agentsOpenAtom = atom({ plugin: 'dev-hud', key: 'isAgentsOpen' } as const, false)
// «Історія» is folded to one line until the person opens it (h).
const historyOpenAtom = atom({ plugin: 'dev-hud', key: 'isHistoryOpen' } as const, false)
// Open returns last seen per ticket: a new one is told once, the first look only remembers.
const historySeenAtom = atom({ plugin: 'dev-hud', key: 'historySeen' } as const, {} as Record<string, number>)
const notifyModeAtom = atom({ plugin: 'dev-hud', key: 'notifyMode' } as const, 'important' as NoteMode)
const waitingAtom = atom({ plugin: 'dev-hud', key: 'waiting' } as const, null as Waiting | null)
const tickAtom = atom({ plugin: 'dev-hud', key: 'tick' } as const, { frame: 0, now: 0 } as Tick)

const STATUS_COLOR = { M: 'yellow', A: 'green', D: 'red', '?': 'green' } as const
const STATUS_GLYPH = { M: 'M', A: 'A', D: 'D', '?': 'U' } as const
const STATUS_WORD = { M: 'modified', A: 'added', D: 'deleted', '?': 'untracked' } as const
const HOVER_BG = 'rgb(48,52,64)'
// Names stand out from the prose around them, each kind in one colour everywhere:
// theme keys, so a light theme gets its own shades.
const KW = {
  key: 'cyan',
  branch: 'merged',
  agent: 'claude',
  run: 'suggestion',
  command: 'permission',
} as const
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

// Directory → its repo's toplevel: the same folders are edited again and again.
const repoOfDir = new Map<string, string | null>()

// Walks up from the file's directory (a Write may target a folder that does not
// exist yet) until git answers; null outside any repo.
export const findRepo = async ($: EngineInterface, file: string): Promise<string | null> => {
  if (!file.startsWith('/') || file.startsWith('/tmp/')) return null
  const start = dirOf(file)
  const known = repoOfDir.get(start)
  if (known !== undefined) return known
  let dir = start
  for (let i = 0; i < 6 && dir.length > 1; i++) {
    const top = await git($, dir, ['rev-parse', '--show-toplevel'])
    if (top !== null) {
      repoOfDir.set(start, top.trim())
      return top.trim()
    }
    dir = dirOf(dir)
  }
  // Not cached: the folder may be a repo-to-be (a Write into a fresh worktree).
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
      // a binary file, or a delete under --irreversible-delete, has no ---/+++ pair: the mode line says it
      const isDeleted = plus === '+++ /dev/null' || lines.some(l => l.startsWith('deleted file mode '))
      const isAdded = minus === '--- /dev/null' || lines.some(l => l.startsWith('new file mode '))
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

// `git diff --name-status -z` → [status, path] pairs; anything else (a malformed or foreign
// output) yields nothing, and the caller falls back to the parsed diff alone.
export const parseNameStatus = (raw: string): Array<[DiffFile['status'], string]> => {
  const t = raw.split('\0')
  const out: Array<[DiffFile['status'], string]> = []
  for (let i = 0; i + 1 < t.length; i += 2) {
    const s = t[i] ?? ''
    const path = t[i + 1] ?? ''
    if (!/^[ACDMTUX]$/.test(s) || path === '') return []
    out.push([s === 'D' ? 'D' : s === 'A' ? 'A' : 'M', path])
  }
  return out
}

// `git diff --numstat -z` → path → counts (`-`/`-` = binary)
export const parseNumstat = (raw: string): Map<string, { added: number; removed: number; isBinary: boolean }> => {
  const out = new Map<string, { added: number; removed: number; isBinary: boolean }>()
  for (const row of raw.split('\0')) {
    const m = /^(\d+|-)\t(\d+|-)\t(.+)$/s.exec(row)
    if (m === null) continue
    const isBinary = m[1] === '-'
    out.set(m[3] ?? '', { added: isBinary ? 0 : Number(m[1]), removed: isBinary ? 0 : Number(m[2]), isBinary })
  }
  return out
}

// The full file list comes from --name-status/--numstat, which stay small however big the change;
// the diff body (deletes stripped by --irreversible-delete) only supplies hunks, and a body the
// process cap truncated no longer drops files from the list.
export const mergeDiff = (
  parsed: DiffFile[],
  names: Array<[DiffFile['status'], string]>,
  counts: Map<string, { added: number; removed: number; isBinary: boolean }>,
): DiffFile[] => {
  if (names.length === 0) return parsed
  const byPath = new Map(parsed.map(f => [f.path, f]))
  return names.map(([status, path]) => {
    const f = byPath.get(path)
    const c = counts.get(path)
    return {
      path,
      status,
      added: c?.added ?? f?.added ?? 0,
      removed: c?.removed ?? f?.removed ?? 0,
      hunks: f?.hunks ?? '',
      isBinary: c?.isBinary ?? f?.isBinary ?? false,
      isCut: f === undefined ? status !== 'D' : f.isCut,
    }
  })
}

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
  if (!ref) return { repo, branch, base, files: [], error: 'нема спільного предка з origin/main', at }

  // Independent reads of one tree: in parallel, not one after another.
  const [raw, nameStatus, numstat, untracked] = await Promise.all([
    git($, repo, ['diff', ref, '--no-renames', '--no-color', '--no-ext-diff', '--irreversible-delete', '-U3']),
    git($, repo, ['diff', ref, '--no-renames', '--name-status', '-z']),
    git($, repo, ['diff', ref, '--no-renames', '--numstat', '-z']),
    git($, repo, ['ls-files', '--others', '--exclude-standard']),
  ])
  if (raw === null) return { repo, branch, base, files: [], error: 'git diff не вдався', at }
  const files = mergeDiff(parseDiff(raw), parseNameStatus(nameStatus ?? ''), parseNumstat(numstat ?? ''))

  const others = untracked ?? ''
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
  return { repo, branch, base, files, error: skipped > 0 ? `+${skipped} невідстежуваних не показано` : '', at }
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
c=$(git -C "$1" commit-tree "$(git -C "$1" write-tree)" -p HEAD -m dev-hud-probe)
set +e
git -C "$1" merge-tree --write-tree --name-only --no-messages "$2" "$c"
echo "exit:$?"`

// The probe writes throwaway objects into the shared store, so it runs again only when its
// inputs moved: HEAD, origin/dev, or the working tree (`git status` as the fingerprint).
const probeCache = new Map<string, { inputs: string; conflicts: string[] | null }>()
const devConflicts = async ($: EngineInterface, repo: string) => {
  const [heads, status] = await Promise.all([
    git($, repo, ['rev-parse', 'HEAD', 'origin/dev']),
    git($, repo, ['status', '--porcelain=v1', '-z', '--untracked-files=all']),
  ])
  const inputs = `${heads ?? ''}\u0000${status ?? ''}`
  const kept = probeCache.get(repo)
  if (heads !== null && status !== null && kept?.inputs === inputs) return kept.conflicts
  const out = await $.process.run(['sh', '-c', CONFLICT_PROBE, 'sh', repo, 'origin/dev'], { timeoutMs: 20_000 }).catch(() => null)
  const conflicts = out === null ? null : parseConflicts(out.stdout)
  if (heads !== null && status !== null && conflicts !== null) probeCache.set(repo, { inputs, conflicts })
  return conflicts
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

// «Історія»: history.sh answers for the ledger, but only when something it reads moved —
// the ticket's history dir (returns.md, retro-*.md, new rounds), lessons.md, or the live
// scenarios.md that names the capabilities. A ticket with neither dir nor lessons spawns nothing.
const historyCache = new Map<string, { sig: string; info: HistoryInfo | null }>()
const historyOf = async ($: EngineInterface, root: string, key: string): Promise<HistoryInfo | null> => {
  const hist = `${root}/.claude/history`
  const [entries, lessonsAt, scenAt] = await Promise.all([
    $.fs.list(`${hist}/${key}`).catch(() => null),
    $.fs.stat(`${hist}/lessons.md`).then(s => s.mtimeMs).catch(() => null),
    $.fs.stat(`${root}/.claude/work/${key}/scenarios.md`).then(s => s.mtimeMs).catch(() => null),
  ])
  if (entries === null && lessonsAt === null) return null
  const sig = JSON.stringify([(entries ?? []).map(e => `${e.name}:${e.mtimeMs}`).sort(), lessonsAt, scenAt])
  const known = historyCache.get(key)
  if (known?.sig === sig) return known.info
  const out = await $.process.run(['bash', `${root}/.claude/scripts/history.sh`, 'show', key, '--json'], { timeoutMs: 15_000 }).catch(() => null)
  // A failed call keeps the last answer and tries again on the next refresh.
  if (out === null || out.exitCode !== 0) return known?.info ?? null
  const info = parseHistory(out.stdout)
  historyCache.set(key, { sig, info })
  return info
}

// A new open return on the pane's ticket: a notification, once. The first look only remembers.
const tellReturns = async ($: EngineInterface, ticket: TicketInfo | null) => {
  if (ticket === null || ticket.history === undefined) return
  const seen = ((await read($, historySeenAtom)) ?? {})[ticket.key]
  const count = openReturns(ticket.history).length
  if (seen === count) return
  await update($, historySeenAtom, m => ({ ...(m ?? {}), [ticket.key]: count }))
  const note = returnNote(seen, ticket.history, ticket.key)
  if (note !== null) await notify($, 'amber', ticket.key, note)
}

// The ticket around a worktree, from the same files the status line reads:
// work/<KEY>/ (ticket.md · state.md · plan.md · fix-list.md · scenarios.md ·
// specs.red/ · spec-tamper.md), .worktrees/.ports and the status line's PR cache.
// `repo` is null before the ticket has a worktree: the card only, no git.
const ticketInfo = async ($: EngineInterface, root: string, key: string, repo: string | null, branch: string, files: readonly DiffFile[]): Promise<TicketInfo> => {
  const work = `${root}/.claude/work/${key}`
  const cache = `${(await $.env.get('XDG_RUNTIME_DIR').catch(() => null)) || '/tmp'}/istl-cache`
  const [ticketMd, stateMd, planMd, fixMd, scenMd, tamperMd, verifyMd, reviewMd, acRunsMd, ports, prCache, gh, jira, probes] = await Promise.all([
    readOr($, `${work}/ticket.md`),
    readOr($, `${work}/state.md`),
    readOr($, `${work}/plan.md`),
    readOr($, `${work}/fix-list.md`),
    readOr($, `${work}/scenarios.md`),
    readOr($, `${work}/spec-tamper.md`),
    readOr($, `${work}/verify.md`),
    readOr($, `${work}/review.md`),
    readOr($, `${work}/ac-runs.md`),
    readOr($, `${root}/.worktrees/.ports`),
    readOr($, `${cache}/pr-status`),
    readOr($, `${cache}/gh-repo`),
    readOr($, `${cache}/jira-base`),
    readOr($, `${cache}/probes`),
  ])
  const tamper = parseTamper(tamperMd ?? '')
  const judgedAt = await $.fs.stat(`${work}/spec-tamper.md`).then(s => s.mtimeMs).catch(() => 0)
  const specs: SpecMark[] = []
  for (const f of files) {
    if (!/\.spec\.ts$/.test(f.path)) continue
    const frozen = await readOr($, `${work}/specs.red/files/${f.path}`)
    if (frozen === null) continue
    const now = f.status === 'D' || repo === null ? '' : await readOr($, `${repo}/${f.path}`)
    if (now === frozen) continue
    // A verdict older than the spec judged an earlier version of it.
    const editedAt = repo === null ? 0 : await $.fs.stat(`${repo}/${f.path}`).then(s => s.mtimeMs).catch(() => 0)
    const verdict = editedAt > judgedAt ? undefined : tamper.get(f.path)
    specs.push({
      path: f.path,
      ...(verdict ?? { level: 'amber', word: 'CHANGED', note: 'відрізняється від замороженої RED-копії; spec-tamper.sh цю версію ще не оцінював' }),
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
    ...(await (async () => {
      const [gs, conflicts, devFetchedAt] = await Promise.all([
        repo === null ? null : gitState($, repo, branch),
        isNearMerge ? devConflicts($, repo) : null,
        isNearMerge ? fetchedAt($, repo) : null,
      ])
      return { git: gs, conflicts, devFetchedAt }
    })()),
    // criteria() once per read: the lint reuses it
    ...((docs => (computed => ({ acs: computed.items, acSource: computed.source, acExtras: computed.extras, acFindings: acLint(docs, computed) }))(criteria(docs)))(
      { ticket: ticketMd ?? '', plan: planMd ?? '', scenarios: scenMd ?? '', verify: verifyMd ?? '', state: stateMd ?? '', acRuns: acRunsMd ?? '' },
    )),
    history: await historyOf($, root, key).catch(() => null),
    e2eUi: await e2eUiOf($, root, key),
  }
}

// The ticket's Playwright UI mode: e2e.sh ui writes `<pid> <port>` to its run dir; a dead pid is a closed one.
const e2eUiOf = async ($: EngineInterface, root: string, key: string): Promise<{ port: number } | null> => {
  const m = /^(\d+) (\d+)/.exec((await readOr($, `${root}/.claude/e2e/.artifacts/runs/${key}/ui.pid`)) ?? '')
  if (m === null) return null
  const alive = await $.process.run(['kill', '-0', m[1]!], { timeoutMs: 5000 }).catch(() => null)
  return alive?.exitCode === 0 ? { port: Number(m[2]) } : null
}

// `u`: e2e.sh ui opens the ticket's UI mode, or finds the open one, and the browser shows it.
const openE2eUi = async ($: EngineInterface, key: string) => {
  $.ui.toast(`dev-hud: відкриваю e2e UI для ${key}…`)
  const out = await $.process.run(['bash', `${await wsRoot($)}/.claude/scripts/e2e.sh`, 'ui', '--key', key], { timeoutMs: 90_000 }).catch(() => null)
  const url = /READY: (http:\/\/\S+)/.exec(out?.stdout ?? '')?.[1]
  if (url === undefined) {
    // e2e.sh says why on its last stderr line: the serve or the backend is down, the port is taken
    const why = (out?.stderr ?? '').replace(/\x1b\[[0-9;]*m/g, '').trim().split('\n').pop() || 'e2e.sh ui не відповів'
    $.ui.toast(`dev-hud: e2e UI не відкрився — ${why}`)
    return
  }
  await $.process.run(['xdg-open', url], { timeoutMs: 10_000 }).catch(() => null)
  await refresh($)
}

// One refresh at a time. A call while one runs asks for one more after it: two in flight
// could land out of order and draw the older tree last.
let refreshing: Promise<void> | null = null
let isRefreshDue = false
const refresh = ($: EngineInterface): Promise<void> => {
  if (refreshing !== null) {
    isRefreshDue = true
    return refreshing
  }
  refreshing = (async () => {
    try {
      do {
        isRefreshDue = false
        await refreshNow($)
      } while (isRefreshDue)
    } finally {
      refreshing = null
    }
  })()
  return refreshing
}

const refreshNow = async ($: EngineInterface) => {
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
  // The person switched repo or base meanwhile: this answer is for a view no longer shown.
  if ((await read($, repoAtom)) !== repo || (await read($, baseAtom)) !== base) {
    isRefreshDue = true
    return
  }
  await update($, snapAtom, () => ({ ...snap, ticket }))
  if (ticket?.serve === 'boot') startTicker($)
  if (at !== null) translateSoon($, ticket, at.root)
  await tellReturns($, ticket)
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
  if ((await read($, keyAtom)) !== key || (await read($, repoAtom)) !== '') {
    isRefreshDue = true
    return
  }
  await update($, snapAtom, () => ({ repo: '', branch: '', base: 'head' as DiffBase, files: [], error: '', at, ticket }))
  if (ticket.serve === 'boot') startTicker($)
  translateSoon($, ticket, root)
  await tellReturns($, ticket)
}

// One translation at a time; a refresh meanwhile leaves its ticket for the next pass.
let translating: Promise<void> | null = null
let translateNext: { ticket: TicketInfo | null; root: string } | null = null
// A failed request waits this long before the next try: refreshes come every few seconds.
const RETRY_MS = 10 * 60_000
let translateFailedAt = -RETRY_MS
const STORE_UK_MAX = 1500

const translateSoon = ($: EngineInterface, ticket: TicketInfo | null, root: string) => {
  translateNext = { ticket, root }
  if (translating !== null) return
  translating = (async () => {
    try {
      while (translateNext !== null) {
        const next = translateNext
        translateNext = null
        // A translation is a nicety: whatever goes wrong, the English stays on screen.
        if (next.ticket !== null) await translateNow($, next.ticket, next.root).catch(() => undefined)
      }
    } finally {
      translating = null
    }
  })()
}

const translateNow = async ($: EngineInterface, ticket: TicketInfo, root: string) => {
  const known = (await read($, ukAtom)) ?? {}
  const missing = ticketItems(ticket).filter(i => known[i.text] === undefined)
  if (missing.length === 0) return
  // The store first: a text this or another session translated costs nothing.
  const found: Record<string, string> = {}
  const ask: typeof missing = []
  for (const item of missing) {
    const kept = (await $.store.get(storeKey(item.text)).catch(() => undefined)) as { en?: unknown; uk?: unknown } | undefined
    if (kept?.en === item.text && typeof kept.uk === 'string') found[item.text] = kept.uk
    else ask.push(item)
  }
  if (Object.keys(found).length > 0) await update($, ukAtom, m => ({ ...(m ?? {}), ...found }))
  if (ask.length === 0 || (await $.clock.now()) - translateFailedAt < RETRY_MS) return
  await update($, ukBusyAtom, () => true)
  try {
    // What the texts are about: the ticket, and each scenario's requirement and steps.
    const work = `${root}/.claude/work/${ticket.key}`
    const [ticketMd, scenMd] = await Promise.all([readOr($, `${work}/ticket.md`), readOr($, `${work}/scenarios.md`)])
    const about = aboutOf(ticketMd ?? '')
    const scenarios = scenarioContext(scenMd ?? '')
    for (const batch of batches(ask)) {
      const prompt = requestOf(ticket.title, about, batch, scenarios)
      const r = await $.model.complete({ model: MODEL, system: SYSTEM, prompt, maxTokens: 8000, effort: 'medium' }).catch(() => null)
      const list = r !== null && r.isAnswered ? parseReply(r.text, batch.length) : null
      if (list === null) {
        translateFailedAt = await $.clock.now()
        return
      }
      const got: Record<string, string> = {}
      batch.forEach((item, i) => (got[item.text] = list[i] ?? item.text))
      for (const [en, uk] of Object.entries(got)) await $.store.set(storeKey(en), { en, uk }).catch(() => undefined)
      await update($, ukAtom, m => ({ ...(m ?? {}), ...got }))
    }
    // An older prompt's answers go, then the oldest once the store holds too many: it shares 4 MiB with the run timings.
    const all = (await $.store.keys().catch(() => [])) ?? []
    for (const k of all.filter(isStaleKey)) await $.store.delete(k).catch(() => undefined)
    const keys = all.filter(k => k.startsWith(`${VERSION}:`))
    for (const k of keys.slice(0, Math.max(0, keys.length - STORE_UK_MAX))) await $.store.delete(k).catch(() => undefined)
  } finally {
    await update($, ukBusyAtom, () => false)
  }
}

// Bash runs in bursts (a phase script, a test run): at most one refresh per 1.5 s of it.
let pending: { cancel: () => void } | null = null
const refreshSoon = ($: EngineInterface) => {
  if (pending !== null) return
  pending = $.clock.after(1500, () => {
    pending = null
    void refresh($)
  })
}

// The ticket's files change without a tool call of this session: a background subagent's heredoc,
// another session on the same ticket, state-log.sh from a hook. Their mtimes are read every
// WATCH_MS while the pane is open, so the criteria tick when the file does, not at the next call.
const WATCH_MS = 2000
const WATCHED = ['ticket.md', 'state.md', 'plan.md', 'scenarios.md', 'verify.md', 'review.md', 'fix-list.md', 'spec-tamper.md', 'ac-runs.md']
let watcher: { cancel: () => void } | null = null
let watchedSig = ''
let watchedRoot = ''
const startWatcher = ($: EngineInterface) => {
  watcher?.cancel()
  watcher = $.clock.every(WATCH_MS, () => void watchWork($).catch(() => undefined))
}
const watchWork = async ($: EngineInterface) => {
  if (!(await read($, openAtom))) return
  const key = (await read($, snapAtom))?.ticket?.key ?? ''
  if (key === '') return
  if (watchedRoot === '') watchedRoot = await wsRoot($)
  const work = `${watchedRoot}/.claude/work/${key}`
  const times = await Promise.all(WATCHED.map(f => $.fs.stat(`${work}/${f}`).then(s => String(s.mtimeMs)).catch(() => '-')))
  const sig = `${key}|${times.join('|')}`
  const was = watchedSig
  watchedSig = sig
  if (was !== '' && was !== sig) refreshSoon($)
}

// An edit or a launched phase moves the pane after the tool has answered, on a timer:
// a burst of edits (a subagent writing ten files) is one follow, of the last one.
let followTarget: { file: string } | { key: string } | null = null
let followTimer: { cancel: () => void } | null = null
const followSoon = ($: EngineInterface, target: { file: string } | { key: string }) => {
  followTarget = target
  if (followTimer !== null) return
  followTimer = $.clock.after(300, () => {
    followTimer = null
    const t = followTarget
    followTarget = null
    if (t === null) return
    void (async () => {
      if ('key' in t) return followKey($, t.key, false)
      const key = artifactKey(t.file)
      if (key !== null) return followKey($, key, false)
      const repo = await findRepo($, t.file)
      if (repo === null) return
      // `check-ignore` prints an ignored path back: nothing of it would show in the diff.
      if (((await git($, repo, ['check-ignore', t.file])) ?? '').trim() !== '') return
      // The OS repo mid-ticket (a pending e2e spec, a rule) stays off the ticket's board: /dev-hud <path> shows it.
      if (worktreeKey(repo) === null && (await read($, repoAtom)) !== repo && (await sessionKey($)) !== '') return
      await follow($, repo, false)
    })()
  })
}

const KEY_RE = /\b([A-Z][A-Z0-9]+-\d+)\b/

// <root>/.claude/work/<KEY>/… (plan.md, scenarios.md, research.md) → KEY: the planning
// phases write there before or beside the worktree, and it is the ticket's board, not the OS repo.
export const artifactKey = (file: string): string | null =>
  /\/\.claude\/work\/([A-Z][A-Z0-9]+-\d+)\//.exec(file)?.[1] ?? null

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

type Said = { role: string; text: string; toolUses?: readonly { tool: string; input: Record<string, unknown> }[] }

// The ticket the transcript last worked on, newest first: a typed /dev-<phase> KEY, a
// Skill(dev-<phase>) launch, an Edit/Write in work/<KEY>/ or .worktrees/<KEY>/. Reads name nothing.
export const transcriptKey = (messages: readonly Said[]): string | null => {
  for (let i = messages.length - 1; i >= 0; i--) {
    const m = messages[i]
    if (m === undefined) continue
    if (m.role === 'user') {
      const key = typedPhaseKey(m.text)
      if (key !== null) return key
      continue
    }
    for (const use of [...(m.toolUses ?? [])].reverse()) {
      const str = (k: string) => (typeof use.input[k] === 'string' ? (use.input[k] as string) : '')
      const file = str('file_path') || str('notebook_path')
      const key =
        use.tool === 'Skill' ? phaseKey(str('skill'), str('args'))
        : EDIT_TOOLS.has(use.tool) ? artifactKey(file) ?? /\/\.worktrees\/(?:\.merge\/)?([A-Z][A-Z0-9]+-\d+)\//.exec(file)?.[1] ?? null
        : null
      if (key !== null) return key
    }
  }
  return null
}

const claimKey = async ($: EngineInterface, key: string) => {
  await update($, sessionKeyAtom, () => key)
  await update($, repoChosenAtom, () => false)
}

// The session's ticket; asked of the transcript once when an older module left none.
const sessionKey = async ($: EngineInterface): Promise<string> => {
  const kept = (await read($, sessionKeyAtom)) ?? null
  if (typeof kept === 'string') return kept
  const messages = await $.session.messages().catch(() => [])
  const key = Array.isArray(messages) ? transcriptKey(messages as readonly Said[]) ?? '' : ''
  await update($, sessionKeyAtom, () => key)
  return key
}

// The ticket a pane that drifted onto a plain repo goes back to: the session's, unless the
// person picked that repo with /dev-hud <path>. null when it is where it belongs.
const strayedFrom = async ($: EngineInterface): Promise<string | null> => {
  const repo = await read($, repoAtom)
  if (((await read($, keyAtom)) ?? '') !== '' || worktreeKey(repo) !== null) return null
  if ((await read($, repoChosenAtom)) ?? false) return null
  const key = await sessionKey($)
  return key === '' ? null : key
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
  return key !== '' ? key : repo !== '' ? label(repo) : 'Тікет'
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
  const key = worktreeKey(repo)?.key ?? ''
  await update($, keyAtom, () => key)
  if (key !== '') await claimKey($, key)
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
  await update($, openAcsAtom, () => [])
  await update($, openExtrasAtom, () => [])
}

// Points the pane at a ticket: its worktree when it has one, else the card alone.
const followKey = async ($: EngineInterface, key: string, isAsked: boolean) => {
  await claimKey($, key)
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
  $.ui.toast('dev-hud: не вдалося запустити webstorm')
}

const label = (repo: string) => {
  const wt = /\/\.worktrees\/(?:\.merge\/)?([^/]+)$/.exec(repo)
  return wt ? wt[1] : repo.slice(repo.lastIndexOf('/') + 1)
}

// 90 s → 1m · 5 h → 5h · 3 d → 3d
export const ago = (ms: number) => {
  const m = Math.max(0, Math.floor(ms / 60_000))
  return m < 60 ? `${m} хв` : m < 1440 ? `${Math.floor(m / 60)} год` : `${Math.floor(m / 1440)} дн`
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
      out.set(f.path, { kind: 'conflict', text: 'конфлікт з origin/dev: /dev-merge зупиниться на цьому файлі' })
    } else if (spec !== undefined && spec.level !== 'ok') {
      const why = spec.note !== '' ? ` — ${spec.note}` : ''
      out.set(f.path, { kind: spec.level, text: `RED-спек ${spec.word} проти замороженої копії${why}` })
    } else if (ticket.scope !== null && !noise.has(f.path) && !isPlanned(f.path, ticket.scope)) {
      out.set(f.path, { kind: 'outside', text: 'не названий у plan.md (скоуп · кроки), fix-list.md чи spec map' })
    }
  }
  return out
}

// ── Notifications: what the session tells the person, and where ──────────────
// The person was last seen at the terminal: a prompt, a command, an answer. null: not since a load.
let seenAt: number | null = null
const markSeen = async ($: EngineInterface) => {
  seenAt = await $.clock.now()
}
const NOTIFY_MODE = 'notifyMode'
const SOUND: Partial<Record<NoteLevel, string>> = {
  gate: '/usr/share/sounds/freedesktop/stereo/window-attention.oga',
  red: '/usr/share/sounds/freedesktop/stereo/dialog-warning.oga',
}

// Into the feed always; then a toast, a desktop notification and a sound as the level and the
// mode say. `force`: a reminder, which repeats on purpose.
const notify = async ($: EngineInterface, level: NoteLevel, key: string, body: NoteBody, opts: { tookMs?: number; force?: boolean } = {}) => {
  const now = await $.clock.now()
  const notes = (await read($, notesAtom)) ?? []
  const same = (n: Note) => n.level === level && n.key === key && n.title === body.title && (n.lines ?? []).join('\n') === body.lines.join('\n')
  if (!opts.force && notes.some(n => same(n) && now - n.at < REPEAT_MS)) return
  await update($, notesAtom, list => [{ at: now, level, key, title: body.title, lines: body.lines }, ...(list ?? [])].slice(0, FEED_KEPT))
  const mode = (await read($, notifyModeAtom)) ?? 'important'
  const to = channels(level, mode, seenAt === null ? Number.POSITIVE_INFINITY : now - seenAt, opts.tookMs ?? 0)
  if (to.toast) $.ui.toast(toastText(level, key, body), { timeoutMs: level === 'green' ? 5000 : 10_000 })
  // The desktop and the speaker are this machine's own tools; any failure leaves the toast alone.
  if (to.desktop) {
    const title = `${DOT[level]} ${key !== '' ? `${key} · ` : ''}${body.title}`
    void $.process.run(['notify-send', '-a', 'Claude Code', '-u', level === 'green' ? 'normal' : 'critical', title, body.lines.join('\n')], { timeoutMs: 5000 }).catch(() => undefined)
  }
  const sound = SOUND[level]
  if (to.sound && sound !== undefined) void $.process.run(['paplay', sound], { timeoutMs: 5000 }).catch(() => undefined)
}

// The ticket a note is about when its source names none: the pane's, else the session's.
const noteKey = async ($: EngineInterface) => ((await read($, keyAtom)) ?? '') || (await read($, sessionKeyAtom)) || ''

// A question Claude asks (a gate, a decision) blocks the session on the person: the line under the
// prompt counts the wait, a reminder goes out every REMIND_MS, and the answer clears both.
let waitTimer: { cancel: () => void } | null = null
const startWaiting = async ($: EngineInterface, input: unknown) => {
  const { header, text } = questionLine(input)
  const key = await noteKey($)
  const now = await $.clock.now()
  await update($, waitingAtom, () => ({ key, header, text, since: now, remindedAt: now }))
  $.ui.status(waitLine(key, header, 0))
  await notify($, 'gate', key, gateNote(header, text), { force: true })
  waitTimer?.cancel()
  waitTimer = $.clock.every(60_000, () => void remindWaiting($))
}

const remindWaiting = async ($: EngineInterface) => {
  const w = (await read($, waitingAtom)) ?? null
  if (w === null) return
  const now = await $.clock.now()
  $.ui.status(waitLine(w.key, w.header, now - w.since))
  if (now - w.remindedAt < REMIND_MS) return
  await update($, waitingAtom, x => (x === null ? x : { ...x, remindedAt: now }))
  await notify($, 'gate', w.key, gateNote(w.header, w.text, now - w.since), { force: true })
}

const stopWaiting = async ($: EngineInterface) => {
  waitTimer?.cancel()
  waitTimer = null
  await update($, waitingAtom, () => null)
  $.ui.status(undefined)
  // The feed keeps the question, marked answered.
  await update($, notesAtom, list => (list ?? []).map(n => (n.level === 'gate' && n.isDone !== true ? { ...n, isDone: true } : n)))
  await markSeen($)
}

// Hangs are told once per run and per agent silence; an agent's next tool call starts it afresh.
const toldHung = new Set<string>()

// ── Activity: tests, checks and agents at work ───────────────────────────────
// A run starts with the Bash call that launches it (this session's or a subagent's)
// and ends with that call, or, backgrounded, when its log says it is over or the
// task notification arrives. While anything runs a timer advances `tick` (spinners,
// clocks, bars) and every POLL_EVERY frames reads the logs again.

const FRAME_MS = 500
// Logs are read every POLL_EVERY frames (2 s).
const POLL_EVERY = 4
const RUNS_KEPT = 12
const AGENT_LINGER_MS = 15_000
// A finished subagent stays in «Агенти» this long, so its work can be read after it ends.
const AGENT_KEPT_MS = 10 * 60_000
// An agent $.agent.list() no longer names, this long after it started, has ended unseen.
const AGENT_UNLISTED_MS = 30_000
// A result stays bold this long after it lands, so the change catches the eye.
const FLASH_MS = 6_000
// Runs shorter than this end without a toast.
const TOAST_MIN_MS = 20_000
// The run log of a previous run on the slot, silent this long, holds no lock: it was killed.
const HOLDER_STALE_MS = 600_000
const DURATIONS = 'durations'

const xdgDir = async ($: EngineInterface) => (await $.env.get('XDG_RUNTIME_DIR').catch(() => null)) || '/tmp'

const mtimeOf = async ($: EngineInterface, path: string) =>
  path === '' ? null : ((await $.fs.stat(path).catch(() => null))?.mtimeMs ?? null)

type Read = { progress: RunProgress; isOver: boolean; exitCode: number | null }

const isDiffRun = (run: Run) => run.kind === 'e2e' && run.label.endsWith('· diff')

// What a run's log says now. `isOver` only where the log itself can tell (a suite
// summary, the e2e footer); a foreground call's end is the call returning.
const readProgress = async ($: EngineInterface, run: Run): Promise<Read> => {
  const base = { ...NO_PROGRESS, ...run.progress }
  if (run.kind === 'check') {
    const files = [...new Set(run.steps.map(s => (s === 'fix' ? 'lint' : s)))]
    const mtimes: Record<string, number | null> = {}
    for (const f of files) mtimes[f] = await mtimeOf($, `${run.log}/${f}.log`)
    const stage = checkStage(run.steps, mtimes, run.startedAt)
    const liveAt = Math.max(0, ...Object.values(mtimes).map(m => (m !== null && m >= run.startedAt - 1000 ? m : 0))) || null
    if (stage !== 'test') return { progress: { ...base, stage, liveAt }, isOver: false, exitCode: null }
    const t = parseVitest((await readOr($, `${run.log}/test.log`)) ?? '')
    // test is fe-check's last step: its summary ends the run.
    return { progress: { ...base, ...t, stage: t.isOver ? 'test' : `test · ${t.stage}`, liveAt }, isOver: t.isOver && run.steps[run.steps.length - 1] === 'test', exitCode: null }
  }
  if (run.kind === 'unit') {
    const log = run.log !== '' ? run.log : run.taskOutput
    if (log === '') return { progress: base, isOver: false, exitCode: null }
    const liveAt = await mtimeOf($, log)
    // Not written since the run began: an earlier run's log, nothing about this one.
    if (liveAt === null || liveAt < run.startedAt - 1000) return { progress: { ...base, stage: 'starting', liveAt: null }, isOver: false, exitCode: null }
    const t = parseVitest((await readOr($, log)) ?? '')
    return { progress: { ...base, ...t, liveAt }, isOver: t.isOver, exitCode: null }
  }
  const [text, logAt] = await Promise.all([readOr($, run.log), mtimeOf($, run.log)])
  const p = parsePlaywright(text ?? '')
  // The log still holds another run's: ours waits on the lock, or runs its pre-checks.
  if (p.startedAt === null || p.startedAt < run.startedAt - 3000) {
    const isHeld = p.exitCode === null && p.startedAt !== null && logAt !== null && run.startedAt - logAt < HOLDER_STALE_MS
    const holder = isHeld ? `${p.key || p.scope} ${p.progress.done}/${p.progress.total ?? '?'}` : ''
    return {
      progress: { ...base, stage: holder !== '' ? 'waiting for the e2e lock' : 'starting', holder, liveAt: await mtimeOf($, run.taskOutput) },
      isOver: false,
      exitCode: null,
    }
  }
  let summary = p.progress.summary
  if (p.exitCode !== null && run.taskOutput !== '') {
    // --diff prints its NEW / KNOWN verdict after the footer, into the call's own output.
    const diff = /DIFF new-red=(\d+) known-red=(\d+)/.exec((await readOr($, run.taskOutput)) ?? '')
    if (diff !== null) summary = `нових червоних ${diff[1]} · відомих ${diff[2]}`
  }
  return { progress: { ...base, ...p.progress, summary, holder: '', liveAt: logAt }, isOver: p.exitCode !== null, exitCode: p.exitCode }
}

// The log's own verdict when the call printed none.
const stateFrom = (run: Run, r: Read, fallback: RunState): RunState => {
  if (run.kind === 'e2e' && r.exitCode !== null) {
    if (/нових червоних (\d+)/.test(r.progress.summary)) return /нових червоних 0(?!\d)/.test(r.progress.summary) ? 'pass' : 'fail'
    return r.exitCode === 0 ? 'pass' : 'fail'
  }
  if (r.progress.summary !== '') return r.progress.failed > 0 ? 'fail' : 'pass'
  return fallback
}

// running → its end, once: the poll, the call's return and the task notification can race
// for the same run, and only the one that made the change records and toasts it.
const finish = async ($: EngineInterface, id: string, state: RunState, progress: RunProgress) => {
  const now = await $.clock.now()
  let ended: Run | null = null
  await update($, runsAtom, list =>
    (list ?? []).map(r => {
      if (r.id !== id || r.state !== 'running') return r
      ended = r
      return { ...r, state, progress, endedAt: now }
    }),
  )
  const run = ended as Run | null
  if (run === null) return
  const took = now - run.startedAt
  if (state === 'pass' || state === 'fail') {
    const all = ((await $.store.get(DURATIONS).catch(() => null)) ?? {}) as Record<string, number>
    await $.store.set(DURATIONS, { ...all, [run.sig]: took }).catch(() => undefined)
  }
  // A failure is news however short the run; a pass only once it was worth waiting for.
  const note = runNote({ ...run, state, progress }, took)
  if (note !== null && (note.level === 'red' || took >= TOAST_MIN_MS)) {
    await notify($, note.level, run.key || (await noteKey($)), note, { tookMs: took })
  }
}

// The runs a Bash call starts, before it runs; their ids.
const startRuns = async ($: EngineInterface, callId: string, command: string, agentId: string | undefined) => {
  // Every Bash call passes here: the cheap test first.
  if (!/fe-check\.sh|e2e\.sh\s+run|\bng test\b/.test(command)) return []
  const specs = runsOfCommand(command, { root: await wsRoot($), xdg: await xdgDir($) })
  if (specs.length === 0) return []
  const now = await $.clock.now()
  const agent = agentId === undefined ? '' : ((await read($, agentsAtom)) ?? []).find(a => a.id === agentId)?.type ?? 'agent'
  // The last duration rides on the run, so drawing never reads the store.
  const history = ((await $.store.get(DURATIONS).catch(() => null)) ?? {}) as Record<string, number>
  const fresh: Run[] = specs.map(s => ({
    id: `${callId}${s.suffix}`, kind: s.kind, key: s.key, label: s.label, sig: s.sig, steps: s.steps, log: s.log,
    task: '', taskOutput: '', agent, agentId: agentId ?? '', lastMs: history[s.sig] ?? null,
    startedAt: now, endedAt: null, state: 'running', progress: NO_PROGRESS,
  }))
  await update($, runsAtom, list => {
    const rest = (list ?? []).filter(r => !fresh.some(f => f.id === r.id))
    const running = rest.filter(r => r.state === 'running')
    return [...fresh, ...running, ...rest.filter(r => r.state !== 'running').slice(0, RUNS_KEPT)]
  })
  startTicker($)
  return fresh.map(r => r.id)
}

// The tool's answer: its text (the model's and Bash's stdout), and how the call ended.
const resultText = (r: unknown) => {
  const o = r as { text?: unknown; result?: unknown; deny?: unknown; isError?: unknown }
  const res = o.result as { stdout?: unknown; backgroundTaskId?: unknown; interrupted?: unknown; backgroundEndsWithFinalResponse?: unknown } | string | undefined
  return {
    text: [typeof o.text === 'string' ? o.text : '', typeof res === 'string' ? res : typeof res?.stdout === 'string' ? res.stdout : ''].join('\n'),
    task: typeof res === 'object' && typeof res?.backgroundTaskId === 'string' ? res.backgroundTaskId : '',
    isInterrupted: typeof res === 'object' && res?.interrupted === true,
    isDenied: typeof o.deny === 'string',
    isError: o.isError === true,
    // A synchronous subagent's backgrounded command dies with its answer, and no notification follows.
    isTiedToAgent: typeof res === 'object' && res?.backgroundEndsWithFinalResponse === true,
  }
}

// The call came back: over, or moved to the background (its runs go on, read from the logs).
const endRuns = async ($: EngineInterface, ids: readonly string[], result: unknown) => {
  const out = resultText(result)
  const output = out.isDenied ? '' : taskOutputOf(out.text)
  for (const id of ids) {
    const run = (await read($, runsAtom)).find(r => r.id === id)
    if (run === undefined || run.state !== 'running') continue
    // Refused before it ran: whatever its log says is an earlier run's.
    if (out.isDenied) {
      await finish($, id, 'stopped', { ...NO_PROGRESS, summary: 'не запускався' })
      continue
    }
    if (output !== '') {
      const task = out.task || /background with ID: (\w+)/.exec(out.text)?.[1] || ''
      await update($, runsAtom, list => list.map(r => (r.id === id ? { ...r, task, taskOutput: output, isTiedToAgent: out.isTiedToAgent } : r)))
      continue
    }
    const r = await readProgress($, run)
    const verdict = out.isInterrupted ? 'stopped' : verdictOf(run.kind, out.text)
    const summary = run.kind === 'check' ? checkSummary(out.text, r.progress.summary) : r.progress.summary
    await finish($, id, verdict ?? stateFrom(run, r, out.isError ? 'fail' : 'done'), { ...r.progress, summary, stage: '' })
  }
}

// A backgrounded run is over: by the notification, by its agent's end, or found abandoned.
const endBackground = async ($: EngineInterface, run: Run, fallback: RunState) => {
  const r = await readProgress($, run)
  const text = run.taskOutput !== '' ? ((await readOr($, run.taskOutput)) ?? '') : ''
  const summary = run.kind === 'check' ? checkSummary(text, r.progress.summary) : r.progress.summary
  await finish($, run.id, verdictOf(run.kind, text) ?? stateFrom(run, r, fallback), { ...r.progress, summary, stage: '' })
}

// A background call's task ended: its runs are over, whatever their logs got to.
const endTask = async ($: EngineInterface, task: string, status: string) => {
  for (const run of (await read($, runsAtom)).filter(r => r.task === task && r.state === 'running')) {
    await endBackground($, run, status === 'completed' ? 'done' : status === 'failed' ? 'fail' : 'stopped')
  }
}

const LIVE = new Set(['running', 'pending', 'waiting'])

const poll = async ($: EngineInterface, now: number) => {
  for (const run of (await read($, runsAtom)).filter(r => r.state === 'running')) {
    const r = await readProgress($, run)
    const progressed = { ...run, progress: r.progress }
    if (isAbandoned(progressed, now)) {
      await finish($, run.id, 'stopped', { ...r.progress, stage: '', summary: r.progress.summary || 'ні ознак життя — більше не стежу' })
      continue
    }
    if (run.task !== '') {
      // The call's own output carries the verdict (fe-check's RESULT, e2e.sh's PASS / FAIL).
      const text = (await readOr($, run.taskOutput)) ?? ''
      const verdict = verdictOf(run.kind, text)
      if (verdict !== null) {
        const summary = run.kind === 'check' ? checkSummary(text, r.progress.summary) : r.progress.summary
        await finish($, run.id, verdict, { ...r.progress, summary, stage: '' })
        continue
      }
      // A suite whose log says it is over; a --diff e2e run waits for its NEW/KNOWN verdict.
      if (r.isOver && !isDiffRun(run)) {
        await finish($, run.id, stateFrom(run, r, 'done'), { ...r.progress, stage: '' })
        continue
      }
    }
    await update($, runsAtom, list => list.map(x => (x.id === run.id && x.state === 'running' ? { ...x, progress: r.progress } : x)))
    if (r.progress.liveAt !== null && quietLevel(run.kind, r.progress.stage, now - r.progress.liveAt) === 'stuck' && !toldHung.has(run.id)) {
      toldHung.add(run.id)
      await notify($, 'red', run.key || (await noteKey($)), hungRunNote(run, now - r.progress.liveAt))
    }
  }
  for (const a of ((await read($, agentsAtom)) ?? []).filter(x => x.endedAt === null && !x.isInTool && now - x.toolAt > AGENT_SILENT_MS)) {
    if (toldHung.has(a.id)) continue
    toldHung.add(a.id)
    await notify($, 'red', await noteKey($), hungAgentNote(a, now - a.toolAt))
  }
  const listed = await $.agent.list().catch(() => null)
  await update($, agentsAtom, list => {
    const kept = (list ?? []).filter(a => a.endedAt === null || now - a.endedAt < AGENT_KEPT_MS)
    if (listed === null) return kept
    const known = kept.map(a => {
      const info = listed.find(i => i.id === a.id)
      if (info === undefined) {
        return a.endedAt === null && now - a.startedAt > AGENT_UNLISTED_MS ? { ...a, status: 'ended', endedAt: now, isInTool: false } : a
      }
      const named = { ...a, type: a.type === 'agent' ? info.type : a.type, description: a.description || info.description }
      return a.endedAt === null && !LIVE.has(info.status) ? { ...named, status: info.status, endedAt: now, isInTool: false } : named
    })
    const fresh = listed
      .filter(i => LIVE.has(i.status) && !known.some(a => a.id === i.id))
      .map(i => ({ id: i.id, type: i.type, description: i.description, startedAt: now, endedAt: null, status: i.status, tools: 0, tool: '', isInTool: false, toolAt: now }))
    return [...known, ...fresh]
  })
  // The status line probes the serve; a starting one is worth re-reading until it is up.
  const snap = await read($, snapAtom)
  if (snap?.ticket?.serve === 'boot') {
    const probes = (await readOr($, `${await xdgDir($)}/istl-cache/probes`)) ?? ''
    const serve = parseServe(probes, snap.ticket.key)
    if (serve !== 'boot') await update($, snapAtom, s => (s?.ticket ? { ...s, ticket: { ...s.ticket, serve } } : s))
  }
}

const isBusy = async ($: EngineInterface, now: number) => {
  const runs = await read($, runsAtom)
  const agents = (await read($, agentsAtom)) ?? []
  return (
    runs.some(r => r.state === 'running' || (r.endedAt !== null && now - r.endedAt < FLASH_MS)) ||
    agents.some(a => a.endedAt === null || now - a.endedAt < AGENT_LINGER_MS) ||
    (await read($, snapAtom))?.ticket?.serve === 'boot'
  )
}

let ticker: { cancel: () => void } | null = null
let isTicking = false
// Bumped by every start: a tick that found nothing busy stops the timer only if nothing
// started while it was looking.
let tickerAsks = 0
// Frames counted while the pane is closed: nothing draws them, so they are not written.
let hiddenFrame = 0
const startTicker = ($: EngineInterface) => {
  tickerAsks++
  if (ticker !== null) return
  ticker = $.clock.every(FRAME_MS, () => {
    if (isTicking) return
    isTicking = true
    void onTick($).finally(() => { isTicking = false })
  })
}

const onTick = async ($: EngineInterface) => {
  const asks = tickerAsks
  const now = await $.clock.now()
  let frame: number
  if (await read($, openAtom)) {
    frame = (((await read($, tickAtom)) ?? { frame: 0 }).frame ?? 0) + 1
    await update($, tickAtom, () => ({ frame, now }))
  } else {
    frame = ++hiddenFrame
  }
  if (frame % POLL_EVERY === 0) await poll($, now)
  if (!(await isBusy($, now)) && asks === tickerAsks) {
    ticker?.cancel()
    ticker = null
  }
}

const agentUpdate = ($: EngineInterface, id: string, fn: (a: AgentRun) => AgentRun) =>
  update($, agentsAtom, list => (list ?? []).map(a => (a.id === id ? fn(a) : a)))

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: COMMAND,
      description:
        'Панель тікета — етап, критерії, прогони, агенти, події, дифф: /dev-hud [KEY|шлях|main|head|off] · /dev-hud notify all|important|off',
    })
    // A new session starts empty: nothing opens until a /dev-* command names a
    // ticket, an edit or /dev-hud names a repo. Only a hot reload finds one here:
    // the snapshot is rebuilt (one an older version of this module kept lacks
    // newer fields) and the pane goes back unless the person closed it.
    const isFollowing = (await read($, repoAtom)) !== '' || ((await read($, keyAtom)) ?? '') !== ''
    if (isFollowing && !(await read($, offAtom))) {
      // An older module may have left it on the OS repo mid-ticket: back to the ticket.
      const home = await strayedFrom($)
      if (home !== null) await followKey($, home, false)
      else {
        await refresh($)
        await openPane($, false)
      }
    }
    // The person's notify mode outlives the session.
    const mode = await $.store.get(NOTIFY_MODE).catch(() => undefined)
    if (mode === 'all' || mode === 'important' || mode === 'off') await update($, notifyModeAtom, () => mode)
    // Runs an older version recorded from a mere mention of a runner leave with the reload.
    await update($, runsAtom, list => (list ?? []).filter(isRealRun))
    // A reload cancels the old timer; whatever was running keeps being watched.
    if (await isBusy($, await $.clock.now())) startTicker($)
    startWatcher($)
    // A reload while a question waits: its line under the prompt goes on counting.
    if (((await read($, waitingAtom)) ?? null) !== null) {
      waitTimer?.cancel()
      waitTimer = $.clock.every(60_000, () => void remindWaiting($))
    }
    return next(e)
  })

  // A typed /dev-<phase> KEY (/dev-research, /dev-implement, …) switches the pane to that ticket.
  on('prompt.submit', async ($, e, next) => {
    if ((e.origin as { kind?: string } | undefined)?.kind === 'composer') await markSeen($)
    // A background call ended: its runs are over.
    const done = (e.origin as { kind?: string } | undefined)?.kind === 'task-notification' ? parseTaskNotification(e.text) : null
    if (done !== null) await endTask($, done.task, done.status)
    const key = typedPhaseKey(e.text)
    if (key !== null) await followKey($, key, true)
    return next(e)
  })

  on('agent.spawn', async ($, e, next) => {
    const r = await next(e)
    if (r.deny === undefined && r.agentId !== undefined) {
      const id = r.agentId
      const now = await $.clock.now()
      await update($, agentsAtom, list => [
        ...(list ?? []).filter(a => a.id !== id),
        { id, type: e.subagentType, description: e.description, startedAt: now, endedAt: null, status: 'running', tools: 0, tool: '', isInTool: false, toolAt: now, isBackground: e.background === true },
      ])
      startTicker($)
    }
    return r
  })

  // A subagent's run is one turn: its end is the agent's.
  on('turn.complete', async ($, e, next) => {
    const r = await next(e)
    const id = e.agentId
    if (id !== undefined) {
      const now = await $.clock.now()
      await agentUpdate($, id, a => (a.endedAt === null ? { ...a, endedAt: now, isInTool: false, status: e.reason === 'answer' ? 'completed' : e.reason } : a))
      // Its backgrounded commands die with it, and no notification says so.
      for (const run of (await read($, runsAtom)).filter(x => x.state === 'running' && x.agentId === id && x.isTiedToAgent === true)) {
        await endBackground($, run, 'stopped')
      }
    }
    return r
  })

  // Claude Code's own waits: a permission prompt, or a turn ended and idle for a while.
  on('classic.Notification', async ($, e, next) => {
    const kind = String((e as { notification_type?: unknown }).notification_type ?? '')
    const message = String((e as { message?: unknown }).message ?? '')
    // A question of Claude's is told by its own tool call already.
    if ((await read($, waitingAtom)) === null) {
      if (kind === 'permission_prompt') await notify($, 'gate', await noteKey($), permissionNote(message))
      else if (kind === 'idle_prompt') await notify($, 'amber', await noteKey($), IDLE_NOTE)
    }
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
    await markSeen($)
    if (/^notify\b/.test(e.args.trim())) {
      const mode = parseMode(e.args)
      if (mode === null) {
        const now = (await read($, notifyModeAtom)) ?? 'important'
        return { text: `Сповіщення — ${MODE_WORD[now]}. Змінити: /dev-hud notify all | important | off` }
      }
      await update($, notifyModeAtom, () => mode)
      await $.store.set(NOTIFY_MODE, mode).catch(() => undefined)
      return { text: `Сповіщення — ${MODE_WORD[mode]}.` }
    }
    // A bare /dev-hud is the session's ticket when the pane drifted off it.
    const arg = e.args.trim() || ((await strayedFrom($)) ?? '')
    if (arg === 'off') {
      await update($, offAtom, () => true)
      await $.ui.close({ id: PANE })
      return { text: 'Панель закрито; /dev-hud поверне її.' }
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
      await claimKey($, arg)
    } else if (arg !== '') {
      const root = await $.session.cwd()
      const target = arg.startsWith('/') ? arg : `${root}/${arg}`
      const top = await git($, target, ['rev-parse', '--show-toplevel'])
      if (top === null) return { text: `Це не git-репозиторій: ${target}` }
      const key = worktreeKey(top.trim())?.key ?? ''
      await update($, repoAtom, () => top.trim())
      await update($, keyAtom, () => key)
      if (key !== '') await claimKey($, key)
      else await update($, repoChosenAtom, () => true)
    }
    const isFollowing = () => Promise.all([read($, repoAtom), read($, keyAtom)]).then(([r, k]) => r !== '' || (k ?? '') !== '')
    if (!(await isFollowing())) {
      return { text: 'Ще нема репозиторію: зміни файл у ньому або /dev-hud <KEY|шлях>.' }
    }
    await refresh($)
    if (!(await isFollowing())) return { text: 'Цього worktree вже нема.' }
    await openPane($, true)
    const repo = await read($, repoAtom)
    if (repo === '') return { text: `Панель тікета ${await read($, keyAtom)}: worktree ще нема.` }
    const shown = (await read($, snapAtom))?.base ?? (await read($, baseAtom))
    return { text: `Панель: ${label(repo)}, порівняння з ${shown === 'head' ? 'HEAD' : 'main'}.` }
  })

  // Runs every tool call, the subagents' too: before the tool only what must be seen while
  // it runs (a test run starting, an agent in a tool), one write each; the diff follows later.
  on('tool.call', async ($, e, next) => {
    const tool = String(e.tool)
    const agentId = (e as { agentId?: string }).agentId
    if (agentId !== undefined) {
      const now = await $.clock.now()
      let isNew = false
      const what = toolWhat(tool, e as unknown as Record<string, unknown>)
      await update($, agentsAtom, list => {
        const all = list ?? []
        isNew = !all.some(a => a.id === agentId)
        // One spawned before a reload: $.agent.list() names it on the next poll.
        const known = isNew ? [...all, { id: agentId, type: 'agent', description: '', startedAt: now, endedAt: null, status: 'running', tools: 0, tool: '', isInTool: false, toolAt: now }] : all
        const short = toolName(tool)
        return known.map(a => {
          if (a.id !== agentId) return a
          const edited = a.edited ?? []
          return {
            ...a, tools: a.tools + 1, tool, what, isInTool: true, toolAt: now,
            kinds: { ...(a.kinds ?? {}), [short]: ((a.kinds ?? {})[short] ?? 0) + 1 },
            trail: [{ tool: short, what }, ...(a.trail ?? [])].slice(0, 4),
            edited: EDIT_TOOLS.has(tool) && what !== '' && !edited.includes(what) ? [...edited, what] : edited,
          }
        })
      })
      if (isNew) startTicker($)
      toldHung.delete(agentId)
    }
    if (tool === 'AskUserQuestion' && agentId === undefined) {
      // Telling the person never stands between them and the question.
      await startWaiting($, e).catch(() => undefined)
      try {
        return await next(e)
      } finally {
        await stopWaiting($).catch(() => undefined)
      }
    }
    const callId = (e as { tool_use_id?: string }).tool_use_id ?? `call-${await $.clock.now()}`
    const runIds = tool === 'Bash' ? await startRuns($, callId, String((e as { command?: unknown }).command ?? ''), agentId) : []
    const result = await next(e)
    if (runIds.length > 0) await endRuns($, runIds, result)
    if (agentId !== undefined) {
      const now = await $.clock.now()
      await agentUpdate($, agentId, a => (a.tool === tool ? { ...a, isInTool: false, toolAt: now } : a))
    }
    if (EDIT_TOOLS.has(tool)) {
      const input = e as unknown as { file_path?: string; notebook_path?: string }
      const file = input.file_path ?? input.notebook_path
      if (file !== undefined) followSoon($, { file })
    } else if (tool === 'Skill') {
      // A phase launched from a selector pick: Skill(dev-implement, "ISTL-7700").
      const input = e as unknown as { skill?: string; args?: string }
      const key = phaseKey(input.skill ?? '', input.args ?? '')
      if (key !== null) followSoon($, { key })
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
    // `?? `: state an older module left has neither.
    const openAcs = (await read($, openAcsAtom)) ?? []
    const isAcFolded = (await read($, acFoldedAtom)) ?? false
    const acGroupsFolded = (await read($, acGroupsFoldedAtom)) ?? []
    const openExtras = (await read($, openExtrasAtom)) ?? []
    const ukMap = (await read($, ukAtom)) ?? {}
    const isUkBusy = (await read($, ukBusyAtom)) ?? false
    const isOriginal = (await read($, originalAtom)) ?? false
    // The criteria in Ukrainian; the English text until its translation lands, or when asked (e).
    const tr = (text: string) => (isOriginal ? text : ukMap[text.trim()] ?? text)
    const width = Math.max(40, e.props.bodyColumns)

    if (snap === null || (repo === '' && (snap.ticket ?? null) === null)) {
      return (
        <Box flexDirection="column" paddingX={1}>
          <Text bold>Поки нема чого показати</Text>
          <Text dimColor>Зміни файл у репозиторії або введи /dev-hud KEY, щоб відкрити worktree тікета.</Text>
        </Box>
      )
    }

    const base = snap.base
    // A snapshot kept from before a reload may predate the ticket field.
    const ticket = snap.ticket ?? null
    // What runs right now and the last results; `tick` moves only while something runs.
    const tick = (await read($, tickAtom)) ?? { frame: 0, now: 0 }
    const runs = visibleRuns((await read($, runsAtom)) ?? [], ticket?.key ?? '')
    const agents = ((await read($, agentsAtom)) ?? []).filter(a => a.endedAt === null || tick.now - a.endedAt < AGENT_KEPT_MS)
    const now = Math.max(tick.now, snap.at)
    const spin = spinner(tick.frame)
    const isRunning = runs.some(r => r.state === 'running') || agents.some(a => a.endedAt === null)
    const barWidth = Math.max(10, Math.min(32, width - 30))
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
        <Text dimColor>{'бінарний'.padStart(statsWidth)}</Text>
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
      state === null ? undefined : <Text color={state === 'up' ? 'green' : state === 'boot' ? 'yellow' : undefined} dimColor={state === 'down'}>{state === 'boot' ? spinner(tick.frame) : '●'} </Text>

    const diffBody = (f: DiffFile) =>
      f.isBinary || f.hunks === '' ? (
        <Text dimColor>{f.status === 'D' ? '  видалено' : f.isBinary ? '  бінарний або завеликий, щоб показати' : '  текст не змінився'}</Text>
      ) : (
        <Box flexDirection="column">
          <Code source={f.hunks} format="diff" path={f.path} />
          {f.isCut ? (
            <Text dimColor>  … показано перші {CODE_MAX} символів, решта в IDE</Text>
          ) : null}
        </Box>
      )

    const pr = ticket?.pr ?? null
    const phase =
      ticket === null ? null : ticket.phase === null ? (
        <Text dimColor>state.md ще нема</Text>
      ) : (
        <Text bold color={ticket.phase.isGate ? 'yellow' : undefined}>
          {ticket.phase.label}
          <Text dimColor={!ticket.phase.isGate}>{ticket.phase.step <= 11 ? ` ${ticket.phase.step}/11` : ''}</Text>
          {ticket.phase.isGate ? '  🔒 чекає на тебе' : ''}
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
                  {ticket.serve === 'down' ? ' зупинено' : ticket.serve === 'boot' ? ' стартує' : ''}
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
                <Text color={pr.state === 'merged' ? KW.branch : pr.state === 'open' ? 'green' : pr.state === 'closed' ? 'red' : undefined} dimColor={!['merged', 'open', 'closed'].includes(pr.state)}> {pr.state}</Text>
                {pr.ci === 'fail' ? <Text color="red"> ✗ CI</Text> : pr.ci === 'pending' ? <Text color="yellow"> • CI</Text> : null}
                {pr.mergeable === 'conflict' ? <Text color="yellow"> конфлікт</Text> : null}
              </Text>,
            )
          ) : null}
          {chip('jira', ticket.jira, <Text color="cyan">Jira</Text>)}
          {/* The ticket's e2e tests in Playwright UI mode: open → the link, else `u` opens one. */}
          {ticket.port !== null
            ? (ticket.e2eUi ?? null) !== null
              ? chip('e2e-ui', `http://127.0.0.1:${ticket.e2eUi?.port}`, <Text color="cyan">e2e UI</Text>, <Text color="green">● </Text>)
              : action('e2e-ui', 'e2e UI', () => openE2eUi($, ticket.key), 'u')
            : null}
        </Box>
      )

    // ── Activity rows ──

    const cellsBar = (c: Cells) => (
      <Text>
        <Text color="green">{'▰'.repeat(c.pass)}</Text>
        <Text color="red">{'▰'.repeat(c.fail)}</Text>
        {/* The head blinks where the work stands. */}
        <Text color="cyan" dimColor={tick.frame % 4 >= 2}>{'▰'.repeat(c.head)}</Text>
        <Text dimColor>{'▱'.repeat(c.empty)}</Text>
      </Text>
    )
    // No count and no history: a block that sweeps back and forth.
    const sweepBar = () => {
      const at = bounce(tick.frame, barWidth)
      return (
        <Text>
          <Text dimColor>{'▱'.repeat(at)}</Text>
          <Text color="cyan">{'▰'.repeat(4)}</Text>
          <Text dimColor>{'▱'.repeat(Math.max(0, barWidth - at - 4))}</Text>
        </Text>
      )
    }

    // `unit · full suite`: the kind of run is the keyword, the rest says which.
    const runLabel = (text: string, isDim = false) => {
      const at = text.indexOf(' · ')
      return (
        <Text>
          <Text bold color={KW.run} dimColor={isDim}>{at === -1 ? text : text.slice(0, at)}</Text>
          {at === -1 ? null : <Text dimColor={isDim}>{text.slice(at)}</Text>}
        </Text>
      )
    }
    const right = (text: string, color?: string) => <Text color={color} dimColor={color === undefined}>{text}</Text>
    const row = (key: string, left: RenderChildren, end: RenderChildren) => (
      <Box key={key} flexDirection="row" justifyContent="space-between" columnGap={2}>
        <Text wrap="truncate-end">{left}</Text>
        {end}
      </Box>
    )

    // fe-check's steps in a line: done, the one running, the ones to come.
    const stepLine = (r: Run) => {
      const at = r.steps.indexOf(r.progress.stage.split(' ')[0] ?? '')
      return (
        <Text>
          {r.steps.map((s, i) => (
            <Text key={`st:${s}`}>
              {i > 0 ? <Text dimColor>  </Text> : null}
              {i < at ? <Text color="green">✓ {s}</Text> : i === at ? <Text color="cyan" bold>{spin} {s}</Text> : <Text dimColor>· {s}</Text>}
            </Text>
          ))}
          {r.progress.stage.includes(' · ') ? <Text dimColor>{`  ${stageWord(r.progress.stage.slice(r.progress.stage.indexOf(' · ') + 3))}`}</Text> : null}
        </Text>
      )
    }

    const runningRow = (r: Run) => {
      const p = { ...NO_PROGRESS, ...r.progress }
      const elapsed = now - r.startedAt
      const last = r.lastMs ?? undefined
      const guess = estimate(elapsed, last)
      const isWaiting = p.stage === 'waiting for the e2e lock'
      const quiet = p.liveAt === null ? null : quietLevel(r.kind, p.stage, now - p.liveAt)
      const isLong = last !== undefined && elapsed > 2 * last
      const counted = r.kind === 'e2e' && p.total !== null && p.total > 0
      const stage = r.kind === 'check' ? '' : stageWord(p.stage)
      return (
        <Box key={`run:${r.id}`} flexDirection="column">
          {row(
            `rh:${r.id}`,
            <Text>
              <Text color={isWaiting ? 'yellow' : 'cyan'} bold>{spin} </Text>
              {/* fe-check's steps get their own line below; naming them in the head too said them twice */}
              {runLabel(r.kind === 'check' && r.steps.length > 1 ? r.label.split(' · ')[0] ?? r.label : r.label)}
              {r.agent !== '' ? <Text color={KW.agent}>{`  ${r.agent}`}</Text> : null}
              {stage !== '' && !counted ? <Text color={isWaiting ? 'yellow' : undefined} dimColor={!isWaiting}>{`  ${stage}`}</Text> : null}
              {isWaiting && p.holder !== '' ? (
                <Text>
                  <Text dimColor> · </Text>
                  <Text bold color={KW.key}>{p.holder.split(' ')[0]}</Text>
                  <Text dimColor>{` ${p.holder.split(' ').slice(1).join(' ')} ще йде`}</Text>
                </Text>
              ) : null}
            </Text>,
            right(counted ? `${p.done}/${p.total}  ${clock(elapsed)}` : clock(elapsed), 'cyan'),
          )}
          <Text wrap="truncate-end">
            {'  '}
            {r.kind === 'check' ? (
              stepLine(r)
            ) : counted ? (
              <Text>
                {cellsBar(doneBar(p.passed, p.failed, p.total ?? 0, barWidth))}
                <Text color="green">{`  ✓${p.passed}`}</Text>
                {p.failed > 0 ? <Text color="red">{` ✗${p.failed}`}</Text> : null}
                {p.skipped > 0 ? <Text dimColor>{` −${p.skipped}`}</Text> : null}
              </Text>
            ) : guess !== null && !isWaiting ? (
              <Text>
                {cellsBar(fractionBar(guess, barWidth))}
                <Text dimColor>{`  ~${Math.round(guess * 100)}% від минулого ${clock(last ?? 0)}`}</Text>
              </Text>
            ) : (
              sweepBar()
            )}
            {r.kind !== 'e2e' && p.failed > 0 ? <Text color="red">{`  ✗ уже ${p.failed} впало`}</Text> : null}
          </Text>
          {counted && p.last !== '' ? (
            <Text wrap="truncate-end">
              <Text dimColor>{'  '}останній </Text>
              <Text color={p.isLastFailed ? 'red' : 'green'}>{p.isLastFailed ? '✗' : '✓'}</Text> <Text italic>{p.last}</Text>
            </Text>
          ) : null}
          {quiet === 'slow' || quiet === 'stuck' ? (
            <Text color={quiet === 'stuck' ? 'red' : 'yellow'}>
              {'  '}тиша в лозі {since(now - (p.liveAt ?? now))}{quiet === 'stuck' ? ' — схоже, зависло' : ''}
            </Text>
          ) : isLong ? (
            <Text color="yellow">{'  '}довше, ніж зазвичай: минулого разу {clock(last ?? 0)}</Text>
          ) : null}
        </Box>
      )
    }

    const RESULT_MARK = { pass: ['✓', 'green'], fail: ['✗', 'red'], timeout: ['⏱', 'yellow'], stopped: ['■', undefined], done: ['●', undefined], running: ['', undefined] } as const
    const resultRow = (r: Run) => {
      const [glyph, color] = RESULT_MARK[r.state]
      const ended = r.endedAt ?? now
      const isFresh = now - ended < FLASH_MS
      const summary = r.progress.summary || (r.state === 'timeout' ? 'тайм-аут' : r.state === 'stopped' ? 'зупинено' : r.state === 'pass' ? 'пройшло' : r.state === 'fail' ? 'впало' : 'завершено')
      return row(
        `run:${r.id}`,
        <Text>
          <Text color={color} bold>{glyph} </Text>
          {runLabel(r.label, false)}
          {r.agent !== '' ? <Text color={KW.agent} dimColor={!isFresh}>{`  ${r.agent}`}</Text> : null}
          <Text color={color} bold={isFresh}>{`  ${summary}`}</Text>
        </Text>,
        right(`${clock(ended - r.startedAt)} · ${since(now - ended)} тому`),
      )
    }

    // A subagent: who, the task, its clock; open — its tools by kind, what it does now, what before, what it changed.
    const AG_LABEL = 11
    const AG_TOOL = 6
    const agLabel = (text: string) => <Text dimColor>{`  ${text}`.padEnd(AG_LABEL + 2)}</Text>
    const agTool = (tool: string) => <Text bold>{toolName(tool).padEnd(AG_TOOL)}</Text>
    const agentRow = (a: AgentRun) => {
      const tally = toolTally(a.kinds ?? {})
      // Calls made before this module counted them by tool.
      const untallied = a.tools - Object.values(a.kinds ?? {}).reduce((n, k) => n + k, 0)
      const edited = a.edited ?? []
      const editedLine =
        edited.length === 0 ? null : (
          <Text key={`age:${a.id}`} wrap="truncate-end">
            {agLabel('змінив')}
            <Text color="yellow">{edited.slice(-4).join(', ')}</Text>
            {edited.length > 4 ? <Text dimColor>{`  +${edited.length - 4}`}</Text> : null}
          </Text>
        )
      if (a.endedAt !== null) {
        const ok = a.status === 'completed'
        return (
          <Box key={`ag:${a.id}`} flexDirection="column">
            {row(
              `agd:${a.id}`,
              <Text>
                <Text color={ok ? 'green' : 'red'}>{ok ? '✓' : '✗'} </Text>
                <Text color={KW.agent} dimColor>{a.type}</Text>
                {a.description !== '' ? <Text dimColor>{`  ${a.description}`}</Text> : null}
                <Text dimColor>{`  ${ok ? 'готово' : a.status === 'ended' ? 'завершився' : a.status}${a.tools > 0 ? ` · ${uk(a.tools, 'інструмент', 'інструменти', 'інструментів')}` : ''} · ${since(now - a.endedAt)} тому`}</Text>
              </Text>,
              right(clock(a.endedAt - a.startedAt)),
            )}
            {editedLine}
          </Box>
        )
      }
      const idle = now - a.toolAt
      const isQuiet = !a.isInTool && idle > 180_000
      const what = a.what ?? ''
      const trail = (a.trail ?? []).slice(a.isInTool ? 1 : 0, (a.isInTool ? 1 : 0) + 3)
      return (
        <Box key={`ag:${a.id}`} flexDirection="column">
          {row(
            `agh:${a.id}`,
            <Text>
              <Text color="magenta" bold>{spin} </Text>
              <Text bold color={KW.agent}>{a.type}</Text>
              {a.description !== '' ? <Text>{`  ${a.description}`}</Text> : null}
              {a.isBackground === true ? <Text dimColor>  · у фоні</Text> : null}
            </Text>,
            right(clock(now - a.startedAt), 'magenta'),
          )}
          <Text wrap="truncate-end">
            {agLabel('зараз')}
            {a.isInTool ? (
              <Text>
                {agTool(a.tool)}
                <Text color="cyan">{`${since(idle).padEnd(6)}`}</Text>
                {what !== '' ? <Text>{` ${what}`}</Text> : null}
              </Text>
            ) : (
              <Text color={isQuiet ? 'yellow' : undefined} dimColor={!isQuiet}>
                {a.tool === '' ? `стартує ${since(now - a.startedAt)}` : `думає ${since(idle)}`}
                {isQuiet ? ' — давно мовчить' : ''}
              </Text>
            )}
          </Text>
          {/* The calls before, one a line, newest first: the tool in its column, then what it was about. */}
          {trail.map((t, i) => (
            <Text key={`agt:${a.id}:${i}`} wrap="truncate-end" dimColor>
              {agLabel(i === 0 ? 'перед тим' : '')}
              {agTool(t.tool)}
              <Text>{`${''.padEnd(6)} ${t.what}`}</Text>
            </Text>
          ))}
          {a.tools === 0 ? null : (
            <Text wrap="truncate-end">
              {agLabel('усього')}
              <Text bold>{a.tools}</Text>
              <Text dimColor>{` ${uk(a.tools, 'виклик', 'виклики', 'викликів').replace(/^\d+ /, '')}`}</Text>
              {tally !== '' ? <Text dimColor>{`  ${tally}${untallied > 0 ? ` · ще ${untallied}` : ''}`}</Text> : null}
            </Text>
          )}
          {editedLine}
        </Box>
      )
    }

    // Folded: the newest run in a line — running, its count, its clock and a hang; done, its verdict.
    const foldedRun = (r: Run) => {
      if (r.state === 'running') {
        const p = { ...NO_PROGRESS, ...r.progress }
        const quiet = p.liveAt === null ? null : quietLevel(r.kind, p.stage, now - p.liveAt)
        const counted = r.kind === 'e2e' && p.total !== null && p.total > 0
        const isWaiting = p.stage === 'waiting for the e2e lock'
        return (
          <Text wrap="truncate-end">
            <Text color={isWaiting ? 'yellow' : 'cyan'} bold>{`  ${spin} `}</Text>
            {runLabel(r.label)}
            {isWaiting ? <Text color="yellow">{`  ${stageWord(p.stage)}${p.holder !== '' ? ` · ${p.holder.split(' ')[0]}` : ''}`}</Text> : null}
            <Text color="cyan">{`  ${counted ? `${p.done}/${p.total}  ` : ''}${clock(now - r.startedAt)}`}</Text>
            {counted && p.failed > 0 ? <Text color="red">{`  ✗${p.failed}`}</Text> : null}
            {quiet === 'stuck' ? <Text color="red"> — схоже, зависло</Text> : quiet === 'slow' ? <Text color="yellow"> — тиша в лозі</Text> : null}
          </Text>
        )
      }
      const [glyph, color] = RESULT_MARK[r.state]
      const ended = r.endedAt ?? now
      const isFresh = now - ended < FLASH_MS
      const summary = r.progress.summary || (r.state === 'timeout' ? 'тайм-аут' : r.state === 'stopped' ? 'зупинено' : r.state === 'pass' ? 'пройшло' : r.state === 'fail' ? 'впало' : 'завершено')
      return (
        <Text wrap="truncate-end">
          <Text color={color} bold>{`  ${glyph} `}</Text>
          {runLabel(r.label, !isFresh)}
          <Text color={color} bold={isFresh}>{`  ${summary}`}</Text>
          <Text dimColor>{`  ${since(now - ended)} тому`}</Text>
        </Text>
      )
    }
    const isTestsOpen = (await read($, testsOpenAtom)) ?? false
    // How loudly a run asks for eyes: 2 failed or stuck · 1 slow · 0 fine.
    const runAlarm = (r: Run) => {
      if (r.state === 'fail' || r.state === 'timeout') return 2
      if (r.state !== 'running') return 0
      const p = { ...NO_PROGRESS, ...r.progress }
      const quiet = p.liveAt === null ? null : quietLevel(r.kind, p.stage, now - p.liveAt)
      return quiet === 'stuck' || (r.kind === 'e2e' && p.failed > 0) ? 2 : quiet === 'slow' ? 1 : 0
    }
    const RUN_ALARM_COLOR = [undefined, 'yellow', 'red'] as const
    // Folded: the loudest running run (its clock says nothing hangs), else the loudest result; +N wears the rest's worst.
    const running = runs.filter(r => r.state === 'running')
    const foldedPick = (running.length > 0 ? running : runs).reduce<Run | undefined>((best, r) => (best === undefined || runAlarm(r) > runAlarm(best) ? r : best), undefined)
    const restAlarm = Math.max(0, ...runs.filter(r => r !== foldedPick).map(runAlarm))
    const AGENTS_SHOWN = 5
    const isAgentsOpen = (await read($, agentsOpenAtom)) ?? false
    // Running ones first, the longest-running on top; finished ones newest first.
    const liveAgents = agents.filter(a => a.endedAt === null).sort((x, y) => x.startedAt - y.startedAt)
    const doneAgents = agents.filter(a => a.endedAt !== null).sort((x, y) => (y.endedAt ?? 0) - (x.endedAt ?? 0))
    // 2: failed, or silent too long · 0: fine.
    const agentAlarm = (a: AgentRun) =>
      a.endedAt !== null ? (a.status === 'completed' ? 0 : 2) : !a.isInTool && now - a.toolAt > 180_000 ? 2 : 0
    // Folded: a silent one first, else the one working longest, else the newest finished.
    const agentPick = liveAgents.find(a => agentAlarm(a) === 2) ?? liveAgents[0] ?? doneAgents[0]
    const foldedAgent = (a: AgentRun) => {
      if (a.endedAt !== null) {
        const ok = a.status === 'completed'
        return (
          <Text wrap="truncate-end">
            <Text color={ok ? 'green' : 'red'}>{`  ${ok ? '✓' : '✗'} `}</Text>
            <Text color={KW.agent} dimColor>{a.type}</Text>
            <Text dimColor>{`  ${ok ? 'готово' : a.status} · ${since(now - a.endedAt)} тому`}</Text>
          </Text>
        )
      }
      const idle = now - a.toolAt
      const isQuiet = agentAlarm(a) === 2
      return (
        <Text wrap="truncate-end">
          <Text color="magenta" bold>{`  ${spin} `}</Text>
          <Text bold color={KW.agent}>{a.type}</Text>
          <Text color="magenta">{`  ${clock(now - a.startedAt)}`}</Text>
          {a.isInTool ? (
            <Text>
              <Text dimColor>  · </Text>
              <Text bold>{toolName(a.tool)}</Text>
              {(a.what ?? '') !== '' ? <Text dimColor>{` ${a.what}`}</Text> : null}
              <Text color="cyan">{`  ${since(idle)}`}</Text>
            </Text>
          ) : (
            <Text color={isQuiet ? 'yellow' : undefined} dimColor={!isQuiet}>{`  · ${a.tool === '' ? 'стартує' : `думає ${since(idle)}`}${isQuiet ? ' — давно мовчить' : ''}`}</Text>
          )}
        </Text>
      )
    }
    const activity =
      runs.length === 0 && agents.length === 0 ? null : (
        <Box flexDirection="column" paddingX={1} marginTop={1}>
          {runs.length === 0 ? null : (
            <Box key="tests-head" flexDirection="row" hover={{ backgroundColor: HOVER_BG }} columnGap={1}>
              <Text>{isTestsOpen ? '▾' : '▸'}</Text>
              <Button key="tests-fold" plain hotkey="t" label="Тестування" hover={{ bold: true }} onPress={() => update($, testsOpenAtom, v => !(v ?? false))} />
              {isTestsOpen || foldedPick === undefined ? <Text dimColor>{`  ${runs.length}`}</Text> : foldedRun(foldedPick)}
              {!isTestsOpen && runs.length > 1 ? <Text color={RUN_ALARM_COLOR[restAlarm]} dimColor={restAlarm === 0}>{`  +${runs.length - 1}`}</Text> : null}
            </Box>
          )}
          {isTestsOpen ? (
            <Box key="tests-body" flexDirection="column" paddingLeft={2}>
              {runs.map(r => (r.state === 'running' ? runningRow(r) : resultRow(r)))}
            </Box>
          ) : null}
          {agents.length === 0 ? null : (
            <Box key="agents-head" flexDirection="row" hover={{ backgroundColor: HOVER_BG }} columnGap={1} marginTop={runs.length > 0 && isTestsOpen ? 1 : 0}>
              <Text>{isAgentsOpen ? '▾' : '▸'}</Text>
              <Button key="agents-fold" plain hotkey="w" label="Агенти" hover={{ bold: true }} onPress={() => update($, agentsOpenAtom, v => !(v ?? false))} />
              {isAgentsOpen || agentPick === undefined ? (
                <Text dimColor>{`  ${[liveAgents.length > 0 ? `${liveAgents.length} працює` : '', doneAgents.length > 0 ? `${doneAgents.length} готово` : ''].filter(x => x !== '').join(' · ')}`}</Text>
              ) : (
                foldedAgent(agentPick)
              )}
              {!isAgentsOpen && agents.length > 1 ? <Text color={agents.some(x => x !== agentPick && agentAlarm(x) === 2) ? 'red' : undefined} dimColor={!agents.some(x => x !== agentPick && agentAlarm(x) === 2)}>{`  +${agents.length - 1}`}</Text> : null}
            </Box>
          )}
          {isAgentsOpen ? (
            <Box key="agents-body" flexDirection="column" paddingLeft={2}>
              {[...liveAgents, ...doneAgents].slice(0, AGENTS_SHOWN).map(agentRow)}
              {agents.length > AGENTS_SHOWN ? <Text dimColor>{`+${agents.length - AGENTS_SHOWN} ще`}</Text> : null}
            </Box>
          ) : null}
        </Box>
      )

    // ── Acceptance criteria: one list in the ticket's order, each criterion a small tree ──
    // A criterion, its headline test (★, always in sight), and under it the sub-criteria: every other
    // scenario that names it, ours (+) and the person's (◆) among them. Folded, the sub-criteria add up
    // to one line and only a failing one shows. A criterion the plan leaves keeps its place, dim; ours
    // and the person's rows that name no criterion stand apart at the end («Поза AC»), so a guard of
    // ours can still never tick a criterion of the ticket.
    const acs = ticket?.acs ?? []
    const extras = ticket?.acExtras ?? []
    // pending = a verify-side finding the next verify round owes (the contract moved past the last round)
    const acFindings = (ticket?.acFindings ?? []).filter(f => !f.pending)
    const acPending = (ticket?.acFindings ?? []).filter(f => f.pending)
    // the scenarios the next verify round owes: their rows in the tree say so instead of looking unchecked
    const pendingScen = new Set(acPending.flatMap(f => (f.kind === 'unjudged' && f.scenario !== undefined ? [f.scenario] : [])))
    const pendingNew = acPending.filter(f => f.kind === 'unjudged')
    const pendingOther = acPending.filter(f => f.kind !== 'unjudged')
    const AC_MARK = {
      pass: ['✓', 'green'], likely: ['≈', 'yellow'], fail: ['✗', 'red'], partial: ['~', 'yellow'], skipped: ['–', undefined],
      open: [' ', undefined], uncovered: ['?', 'yellow'], deferred: ['»', undefined],
    } as const
    const SCEN_MARK = { pass: ['✓', 'green'], likely: ['≈', 'yellow'], fail: ['✗', 'red'], partial: ['~', 'yellow'], skipped: ['–', undefined], open: ['·', undefined] } as const
    const inRound = acs.filter(a => a.state !== 'deferred')
    const deferred = acs.filter(a => a.state === 'deferred')
    const acCount = { pass: 0, likely: 0, fail: 0, partial: 0, skipped: 0, open: 0, uncovered: 0, deferred: 0 }
    for (const a of inRound) acCount[a.state]++
    // `[✓]  ` takes 5 cells (no number: the order is the ticket's); the text keeps its beginning, where a
    // criterion says what it is about.
    const acRoom = Math.max(12, width - 7 - 2)
    const cutEnd = (text: string, room: number) => (text.length <= room ? text : `${text.slice(0, Math.max(1, room - 1)).trimEnd()}…`)
    // One criterion open at a time: opening another closes the one before, so the list stays a list.
    const openAc = openAcs.at(-1)
    const toggleAc = (n: number) => update($, openAcsAtom, l => ((l ?? []).at(-1) === n ? [] : [n]))
    const toggleExtra = (name: string) => update($, openExtrasAtom, l => ((l ?? []).includes(name) ? (l ?? []).filter(x => x !== name) : [...(l ?? []), name]))
    const toggleGroup = (g: string) => update($, acGroupsFoldedAtom, l => ((l ?? []).includes(g) ? (l ?? []).filter(x => x !== g) : [...(l ?? []), g]))
    const fateLabel = (a: (typeof acs)[number]) =>
      a.fate === 'later' ? (/\bstep (\d+)/i.exec(a.fateNote) ? `крок ${/\bstep (\d+)/i.exec(a.fateNote)?.[1]}` : 'пізніше')
      : a.fate === 'post-release' ? 'після релізу'
      : a.fate === 'every' ? 'кожен коміт'
      : a.fate === 'not-fe' ? 'не FE'
      : a.fate === 'already' ? 'вже так'
      : ''
    // What ticked a scenario verify did not name in its own row: said, so a guess never reads as a check.
    const BASIS_WORD: Record<string, string> = {
      verdict: 'лише загальний вердикт PASS — рядка під цією назвою нема',
      loose: 'рядок verify названо не дослівно — перейменувати',
      criterion: 'рядок verify лише за номером AC',
      specs: 'unit-спеки зелені',
    }
    type Scen = (typeof acs)[number]['scenarios'][number]
    const allOf = (a: (typeof acs)[number]): Scen[] => [...a.scenarios, ...(a.children ?? [])]
    // What kind of proof it is, in words: the test's name stays technical, the kind does not.
    const KIND_WORD: Record<string, string> = { unit: 'unit', e2e: 'e2e', check: 'команда', manual: 'вручну', verify: 'verify' }
    // Each kind in a colour of its own, in a column before the words: which proof it is reads at a glance.
    const KIND_COLOR: Record<string, string | undefined> = { unit: KW.run, e2e: KW.agent, check: KW.command, manual: undefined }
    const kindTag = (route: string) => (
      <Text color={KIND_COLOR[route]} dimColor={route === 'manual'} bold={route !== 'manual'}>{(KIND_WORD[route] ?? route).padEnd(9)}</Text>
    )
    // ★ the headline test · + ours · ◆ the person's · ✎ our reading of the criterion; the rest carry no mark
    const SIGN_COLOR: Record<string, string | undefined> = { '★': 'yellow', '+': 'cyan', '◆': 'magenta', '✎': 'magenta' }
    // the mark comes from criteria.ts, so the gate's ac-status marks a row exactly as the pane does
    const signOf = (s: Scen): [string, string | undefined] => {
      const mark = markOf(s)
      return mark === '' ? ['', undefined] : [`${mark} `, SIGN_COLOR[mark]]
    }
    // One proof a line: the verdict, its kind (unit · e2e · команда · вручну) and what it checks, in words, on the
    // left; the test itself (an e2e id, a spec, a command) dim on the right, where a reader's eye can skip it.
    const testLine = (key: string, s: Scen, isOpen: boolean) => {
      const isNextRound = s.state === 'open' && pendingScen.has(s.name)
      const [g, c] = isNextRound ? (['◌', 'cyan'] as const) : SCEN_MARK[s.state]
      const [sign, signColor] = signOf(s)
      const target = shownTarget(s)
      const why = s.origin === 'own' || s.origin === 'user' ? (s.why ?? '') : ''
      // an e2e test the person put off says so where the test would be named
      const how = s.isTestDeferred === true ? (target === '' ? 'тест відкладено' : `${cutEnd(target, 20)} · тест відкладено`) : target === '' ? '' : cutEnd(target, 30)
      return (
        <Box key={key} flexDirection="column">
          <Box flexDirection="row" justifyContent="space-between" columnGap={2}>
            <Text wrap="truncate-end">
              <Text bold color={c}>{g}</Text>
              {'  '}
              {kindTag(s.route)}
              <Text color={signColor}>{sign}</Text>
              <Text bold={s.headline === true} dimColor={s.headline !== true && s.state === 'pass'}>{plain(tr(s.name))}</Text>
              {why !== '' ? <Text color={signColor} dimColor italic>{`  ${plain(tr(why))}`}</Text> : null}
            </Text>
            {/* one line always: a long path is cut, never wrapped under the row */}
            {isNextRound ? (
              <Text wrap="truncate-end">
                {how === '' ? null : <Text dimColor>{`${cutEnd(how, 20)} · `}</Text>}
                <Text color="cyan" dimColor>наступний раунд</Text>
              </Text>
            ) : how === '' ? null : <Text dimColor wrap="truncate-end">{how}</Text>}
          </Box>
          {/* how a tick was reached only when it is a guess (≈): a green spec needs no footnote */}
          {isOpen && s.state === 'likely' && BASIS_WORD[s.basis ?? ''] !== undefined ? (
            <Text wrap="wrap" dimColor italic>{`   ${BASIS_WORD[s.basis ?? '']}`}</Text>
          ) : null}
          {isOpen && s.reading !== null && s.reading !== undefined && s.reading !== '' && s.origin !== 'own' && s.origin !== 'user' ? (
            <Text wrap="wrap" color="magenta" dimColor>{`   наше прочитання: ${plain(tr(s.reading))}`}</Text>
          ) : null}
          {s.note !== '' && s.state !== 'pass' ? (
            <Text wrap={isOpen ? 'wrap' : 'truncate-end'} color={s.state === 'fail' ? 'red' : undefined} dimColor={s.state !== 'fail'}>{`   ${plain(tr(s.note))}`}</Text>
          ) : null}
        </Box>
      )
    }
    // Markdown ticks and Jira braces read as noise to a person: the words alone.
    const plain = (text: string) => text.replace(/`/g, '')
    // The test as a reader would name it: a spec by its subject (`x.component.spec.ts` → `x`), a command
    // or a path only when it says something (`du -sb …`, `perf/compare.md` — not a bare `file` or a route), an e2e id as it is.
    const shownTarget = (s: Scen) => {
      const t = s.target ?? ''
      if (s.route === 'unit') return t.replace(/\.spec\.ts$/, '').replace(/\.(component|service|store|pipe|directive)$/, '')
      if (s.route !== 'check') return t
      // a bare route (`/leads`) says nothing; a command that starts with a path (`/usr/bin/du -sb …`) does
      if (t.startsWith('/') && !/\s/.test(t)) return ''
      // a bare path reads by its last two parts (`perf/compare.md`); a command as it is
      if (!/\s/.test(t) && t.includes('/')) return t.split('/').slice(-2).join('/')
      return /\s/.test(t) ? t : ''
    }
    // How a set of proofs stands after its label: « ✓» when all hold, else what passed, what is a guess, what waits.
    const tallyOf = (l: readonly Scen[]) => {
      const done = l.filter(s => s.state === 'pass' || s.state === 'skipped').length
      const guess = l.filter(s => s.state === 'likely').length
      const wait = l.length - done - guess
      return done === l.length ? ' ✓' : `: ${[done > 0 ? `✓ ${done}` : '', guess > 0 ? `≈ ${guess}` : '', wait > 0 ? `${wait} чекають` : ''].filter(p => p !== '').join(' · ')}`
    }
    const checksWord = (n: number) => uk(n, 'перевірка', 'перевірки', 'перевірок')
    // Folded: the rest under the criterion in one line — its own checks, the hand checks, the ones it shares.
    const subsLine = (key: string, own: readonly Scen[], shared: readonly Scen[]) => {
      const tests = own.filter(s => s.route !== 'manual')
      const byHand = own.filter(s => s.route === 'manual')
      // every kind present, the known ones first: a legacy bare `verify` row is counted and shown too
      const order = ['unit', 'e2e', 'check']
      const routes = [...order, ...[...new Set(tests.map(s => s.route))].filter(r => !order.includes(r))]
      const kinds = routes.map(r => [r, tests.filter(s => s.route === r)] as const).filter(([, l]) => l.length > 0)
      const tail = [
        byHand.length > 0 ? `вручну ${byHand.length}${tallyOf(byHand)}` : '',
        shared.length > 0 ? `${uk(shared.length, 'спільна', 'спільні', 'спільних')} з іншими критеріями` : '',
      ].filter(p => p !== '')
      if (kinds.length === 0 && tail.length === 0) return null
      return (
        <Text key={key} wrap="truncate-end">
          <Text dimColor>{kinds.length > 0 ? `   ще ${checksWord(tests.length)} — ` : '   '}</Text>
          {kinds.map(([r, l], i) => (
            <Text key={`${key}:${r}`}>
              {i > 0 ? <Text dimColor>{' · '}</Text> : null}
              <Text color={KIND_COLOR[r]}>{`${KIND_WORD[r] ?? r} ${l.length}`}</Text>
              <Text dimColor>{tallyOf(l)}</Text>
            </Text>
          ))}
          {tail.length > 0 ? <Text dimColor>{`${kinds.length > 0 ? '   ·   ' : ''}${tail.join('   ·   ')}`}</Text> : null}
        </Text>
      )
    }
    // A proof that names several criteria stands in full under the first; under the others it is «shared».
    // named by the criteria's titles, not their numbers: the list shows no numbers
    const sharedFrom = (l: readonly Scen[]) =>
      [...new Set(l.map(s => s.home ?? s.parents?.[0]).filter((n): n is number => n !== undefined))]
        .map(n => acs.find(a => a.n === n))
        .filter((a): a is (typeof acs)[number] => a !== undefined)
        .map(a => `«${cutEnd(!isOriginal && (a.title ?? '') !== '' ? (a.title ?? '') : tr(a.text), 40)}»`)
        .join(', ')
    const isShared = (s: Scen, n: number) => (s.home ?? s.parents?.[0] ?? n) !== n
    // A labelled paragraph of the opened criterion: the label in a column of its own, the text wrapping after it.
    // The label sits in a fixed column that never wraps or shrinks; the text wraps in the rest.
    const para = (key: string, label: string, text: string, opts: { isDim?: boolean; isSpaced?: boolean } = {}) => (
      <Box key={key} flexDirection="row" marginTop={opts.isSpaced === true ? 1 : 0}>
        <Box width={15} flexShrink={0}>
          <Text color="cyan" bold>{label}</Text>
        </Box>
        <Box flexGrow={1} flexShrink={1}>
          <Text wrap="wrap" dimColor={opts.isDim === true}>{text}</Text>
        </Box>
      </Box>
    )
    // The plan's line for the criterion, named by what it answers: what this round does, or why not now.
    const FATE_LABEL: Record<string, string> = {
      round: 'Ми робимо', later: 'Чому пізніше', 'post-release': 'Чому пізніше', 'not-fe': 'Хто робить', already: 'Чому вже так', every: 'Як тримаємо',
    }
    const groupTitle = (key: string, text: string) => <Text key={key} dimColor bold>{text}</Text>
    // A blank line between criteria: each one — its headline test, its tally — reads as a block of its own.
    const acRow = (a: (typeof acs)[number], i: number) => {
      const [glyph, color] = AC_MARK[a.state]
      const isOpen = openAc === a.n
      const isLater = a.state === 'deferred'
      const isQuiet = a.state === 'open' || a.state === 'skipped' || isLater
      const fate = fateLabel(a)
      // the criterion's own unit run (fe-check.sh ac <n>): `спеки ✓ 17:30` at the right, red when red
      const unitRun = a.unitRun ?? null
      const unitWord = unitRun === null ? '' : `спеки ${unitRun.state === 'fail' ? '✗' : unitRun.state === 'stale' ? '≈' : '✓'} ${unitRun.iso.slice(11, 16)}`
      const room = Math.max(8, acRoom - (fate === '' ? 0 : fate.length + 2) - (unitWord === '' ? 0 : unitWord.length + 2))
      // `e` (оригінал) shows the ticket's own words; otherwise the plan's short title when it has one
      const title = !isOriginal && (a.title ?? '') !== '' ? (a.title ?? '') : tr(a.text)
      // a deferred criterion keeps its ticket rows (ours under it stand in «Поза AC»): drawn when opened,
      // a failed one even folded — its failure is never lost
      const all = isLater ? a.scenarios : allOf(a)
      const head = all.find(s => s.headline === true)
      const shared = all.filter(s => s !== head && isShared(s, a.n))
      const subs = all.filter(s => s !== head && !shared.includes(s))
      const tests = subs.filter(s => s.route !== 'manual')
      const byHand = subs.filter(s => s.route === 'manual')
      const loud = [...subs, ...shared].filter(s => s.state === 'fail' || s.state === 'partial')
      return (
        <Box key={`ac:${a.n}`} flexDirection="column" marginTop={i === 0 ? 0 : 1}>
          <Box key={`acr:${a.n}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }} backgroundColor={isOpen ? HOVER_BG : undefined}>
            <Text>
              <Text dimColor={isQuiet}>[</Text>
              <Text bold color={color} dimColor={a.state === 'skipped' || isLater}>{glyph}</Text>
              <Text dimColor={isQuiet}>]</Text>
              <Text>{'  '}</Text>
            </Text>
            <Button key={`acb:${a.n}`} plain dimColor={(isLater || a.state === 'skipped') && !isOpen} label={cutEnd(title, room).padEnd(room)} hover={{ bold: true }} onPress={() => toggleAc(a.n)} />
            {unitWord === '' ? null : <Text color={unitRun?.state === 'fail' ? 'red' : unitRun?.state === 'stale' ? 'yellow' : 'green'} dimColor={unitRun?.state === 'pass'}>{`  ${unitWord}`}</Text>}
            {fate === '' ? null : <Text dimColor>{`  ${fate}`}</Text>}
          </Box>
          {isOpen ? (
            <Box flexDirection="column" paddingLeft={5} rowGap={0}>
              {/* what Jira asks, at full strength; what we do with it, a line apart and dim */}
              {para(`act:${a.n}`, 'Тікет просить', plain(tr(a.text)), { isSpaced: true })}
              {a.fate !== '' && a.fateNote !== '' ? para(`acp:${a.n}`, FATE_LABEL[a.fate] ?? 'Ми робимо', plain(tr(a.fateNote)), { isDim: true, isSpaced: true }) : null}
              {all.length === 0 && !isLater ? (
                <Text color="yellow">{a.state === 'uncovered' ? 'Жоден сценарій його ще не перевіряє — питання до плану.' : 'Сценаріїв ще нема.'}</Text>
              ) : null}
              {head !== undefined ? (
                <Box flexDirection="column" marginTop={1}>
                  {groupTitle(`acgh:${a.n}`, 'Головний тест')}
                  {testLine(`ach:${a.n}`, head, true)}
                </Box>
              ) : null}
              {tests.length > 0 ? (
                <Box flexDirection="column" marginTop={1}>
                  {groupTitle(`acgt:${a.n}`, `Ще ${checksWord(tests.length)}${tallyOf(tests)}`)}
                  {tests.map((s, i) => testLine(`acs:${a.n}:${i}`, s, true))}
                </Box>
              ) : null}
              {byHand.length > 0 ? (
                <Box flexDirection="column" marginTop={1}>
                  {groupTitle(`acgm:${a.n}`, `Вручну, на око verify${tallyOf(byHand)}`)}
                  {byHand.map((s, i) => testLine(`acm:${a.n}:${i}`, s, true))}
                </Box>
              ) : null}
              {shared.length > 0 ? (
                <Box flexDirection="column" marginTop={1}>
                  {groupTitle(`acgs:${a.n}`, `Спільні з ${sharedFrom(shared)}${tallyOf(shared)}`)}
                  {shared.map((s, i) => testLine(`acx:${a.n}:${i}`, s, true))}
                </Box>
              ) : null}
            </Box>
          ) : (
            <Box flexDirection="column" paddingLeft={5}>
              {/* The headline test is always in sight: it is what says the criterion holds. */}
              {head !== undefined ? testLine(`ach:${a.n}`, head, false) : null}
              {loud.map((s, i) => testLine(`acl:${a.n}:${i}`, s, false))}
              {a.state === 'likely' ? (
                <Text wrap="truncate-end" color="yellow" dimColor>
                  {`   ≈ verify не назвав ${uk(all.filter(s => s.state === 'likely').length, 'сценарій', 'сценарії', 'сценаріїв')} дослівно — ✓ після перейменування рядка`}
                </Text>
              ) : null}
              {/* a deferred criterion folds to its row: only a failure under it speaks */}
              {isLater ? null : subsLine(`acq:${a.n}`, subs.filter(s => !loud.includes(s)), shared.filter(s => !loud.includes(s)))}
            </Box>
          )}
        </Box>
      )
    }
    const extraRow = (x: (typeof extras)[number]) => {
      const [glyph, color] = SCEN_MARK[x.state]
      const isOpen = openExtras.includes(x.name)
      const sign = x.origin === 'own' ? '+' : '◆'
      const why = x.why === '' ? '' : cutEnd(tr(x.why), Math.max(10, Math.floor(acRoom / 2)))
      const room = Math.max(8, acRoom - (why === '' ? 0 : why.length + 2))
      return (
        <Box key={`ax:${x.origin}:${x.name}`} flexDirection="column">
          <Box key={`axr:${x.origin}:${x.name}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }}>
            <Text>
              <Text dimColor={x.state === 'open'}>[</Text>
              <Text bold color={color}>{glyph === '·' ? ' ' : glyph}</Text>
              <Text dimColor={x.state === 'open'}>]</Text>
              <Text color={x.origin === 'own' ? 'cyan' : 'magenta'}>{`  ${sign}  `}</Text>
            </Text>
            <Button key={`axb:${x.origin}:${x.name}`} plain dimColor={x.state === 'pass'} label={cutEnd(tr(x.name), room).padEnd(room)} hover={{ bold: true }} onPress={() => toggleExtra(x.name)} />
            {why === '' ? null : <Text dimColor>{`  ${why}`}</Text>}
          </Box>
          {!isOpen && (x.state === 'fail' || x.state === 'partial') && x.note !== '' ? (
            <Text wrap="truncate-end" color={x.state === 'fail' ? 'red' : 'yellow'}>{'        ↳ '}{tr(x.note)}</Text>
          ) : null}
          {isOpen ? (
            <Box flexDirection="column" paddingLeft={8} marginBottom={1}>
              <Text wrap="wrap" dimColor>
                {/* a list made of verify's rows has no criterion numbers to compare a row's AC with */}
                {ticket?.acSource === 'verify' || (x.parents ?? []).length === 0
                  ? x.origin === 'own' ? 'Тікет цього не просить і жодного критерію не називає: регресія чи наша самоперевірка.' : 'Твоє рішення, що не стоїть під жодним критерієм.'
                  : (x.parents ?? []).some(n => !acs.some(a => a.n === n))
                  ? 'Посилається на критерій, якого в тікеті нема — дивись розбіжності вище.'
                  : 'Стоїть під критерієм, який план відклав: тут, щоб його вердикт було видно.'}
              </Text>
              {testLine(`axs:${x.name}`, { ...x, why: '' }, true)}
            </Box>
          ) : null}
        </Box>
      )
    }
    // The «Поза AC» section's head: its name, how many, a bar, the tally by state, what it is.
    const groupHead = (g: string, title: string, items: readonly { state: string }[], color?: string) => {
      const isFolded = acGroupsFolded.includes(g)
      const n = (st: string) => items.filter(i => i.state === st).length
      const t = { pass: n('pass') + n('skipped'), fail: n('fail'), warn: n('partial'), likely: n('likely'), open: n('open') }
      const cells = (k: number) => (items.length === 0 ? 0 : Math.round((8 * k) / items.length))
      const bar = { pass: cells(t.pass), fail: cells(t.fail), warn: cells(t.warn + t.likely) }
      const rest = Math.max(0, 8 - bar.pass - bar.fail - bar.warn)
      const isAll = items.length > 0 && t.pass === items.length
      return (
        <Box key={`acg:${g}`} flexDirection="row" hover={{ backgroundColor: HOVER_BG }} marginTop={1}>
          <Text color={color}>{isFolded ? '▸ ' : '▾ '}</Text>
          <Button key={`acgb:${g}`} plain label={title.padEnd(10)} hover={{ bold: true }} onPress={() => toggleGroup(g)} />
          <Text wrap="truncate-end">
            <Text bold>{String(items.length).padStart(3)}</Text>
            {'  '}
            <Text color="green">{'▰'.repeat(bar.pass)}</Text>
            <Text color="red">{'▰'.repeat(bar.fail)}</Text>
            <Text color="yellow">{'▰'.repeat(bar.warn)}</Text>
            <Text dimColor>{'▱'.repeat(rest)}</Text>
            {'  '}
            {isAll ? (
              <Text color="green">✓ усі</Text>
            ) : (
              <Text>
                {t.pass > 0 ? <Text color="green">{`✓ ${t.pass}`}</Text> : null}
                {t.fail > 0 ? <Text color="red" bold>{`  ✗ ${t.fail}`}</Text> : null}
                {t.warn > 0 ? <Text color="yellow">{`  ~ ${t.warn}`}</Text> : null}
                {t.likely > 0 ? <Text color="yellow">{`  ≈ ${t.likely} не підтверджено`}</Text> : null}
                {t.open > 0 ? <Text dimColor>{`  · ${t.open} ще не перевірено`}</Text> : null}
              </Text>
            )}
            <Text dimColor>   не стоять під критерієм цього раунду: регресії, самоперевірки, рядки під відкладеними</Text>
          </Text>
        </Box>
      )
    }
    const acDone = acCount.pass + acCount.skipped
    // 12 cells over this round's criteria: done green, failed red, partly or uncovered amber, the rest to go.
    const acCells = (k: number) => (inRound.length === 0 ? 0 : Math.round((12 * k) / inRound.length))
    const acBar = { pass: acCells(acDone), fail: acCells(acCount.fail), warn: acCells(acCount.partial + acCount.uncovered + acCount.likely), rest: 0 }
    acBar.rest = Math.max(0, 12 - acBar.pass - acBar.fail - acBar.warn)
    const uncovered = inRound.filter(a => a.state === 'uncovered').map(a => a.n)
    // a failure of ours under a criterion no ticket row covers is not the criterion's state: counted here
    // ✗ ~ ≈ in the head count proofs, each once wherever it is drawn — under a gap, a deferred criterion, «Поза AC»
    const everyProof = new Map<string, Scen>()
    for (const s of [...acs.flatMap(a => (a.state === 'deferred' ? a.scenarios : allOf(a))), ...extras]) everyProof.set(`${s.route}:${s.key ?? s.name}`, s)
    const proofsIn = (st: Scen['state']) => [...everyProof.values()].filter(s => s.state === st).length
    const fails = proofsIn('fail')
    const partials = proofsIn('partial')
    const guesses = proofsIn('likely')
    // The tests behind this round, each once (a scenario may stand under two criteria): passed of all, per kind.
    const testsByKey = new Map<string, Scen>()
    // a row is one proof wherever it is drawn; one scenario routed twice (unit and e2e) is two
    for (const s of [...inRound.flatMap(allOf), ...extras]) testsByKey.set(`${s.route}:${s.key ?? s.name}`, s)
    const proofs = [...testsByKey.values()]
    const proofsPassed = proofs.filter(s => s.state === 'pass' || s.state === 'skipped').length
    const criteriaBlock =
      acs.length === 0 && extras.length === 0 ? null : (
        <Box flexDirection="column" paddingX={1} marginTop={1}>
          <Box key="ac-head" flexDirection="row" justifyContent="space-between" hover={{ backgroundColor: HOVER_BG }} columnGap={2}>
           <Box flexDirection="row" columnGap={1}>
            <Text color="cyan">{isAcFolded ? '▸' : '▾'}</Text>
            <Button key="ac-fold" plain hotkey="c" label="Критерії приймання" hover={{ bold: true }} onPress={() => update($, acFoldedAtom, v => !v)} />
            <Text wrap="truncate-end">
              {'  '}
              <Text bold color={inRound.length > 0 && acDone === inRound.length ? 'green' : undefined}>{acDone}</Text>
              <Text dimColor>{` з ${inRound.length} виконано  `}</Text>
              <Text color="green">{'▰'.repeat(acBar.pass)}</Text>
              <Text color="red">{'▰'.repeat(acBar.fail)}</Text>
              <Text color="yellow">{'▰'.repeat(acBar.warn)}</Text>
              <Text dimColor>{'▱'.repeat(acBar.rest)}</Text>
              {fails > 0 ? <Text color="red" bold>{`  ✗ ${fails}`}</Text> : null}
              {partials > 0 ? <Text color="yellow" bold>{`  ~ ${partials}`}</Text> : null}
              {acCount.uncovered > 0 ? <Text color="yellow">{`  ? ${acCount.uncovered}`}</Text> : null}
              {guesses > 0 ? <Text color="yellow">{`  ≈ ${guesses}`}</Text> : null}
              {proofs.length > 0 ? <Text dimColor>{`   ·   перевірок ${proofsPassed} з ${proofs.length}`}</Text> : null}
              {deferred.length > 0 ? <Text dimColor>{`   ·   ${deferred.length} відкладено`}</Text> : null}
              {extras.length > 0 ? <Text dimColor>{`   ·   ${extras.length} поза AC`}</Text> : null}
              {ticket?.acSource === 'plan' ? <Text dimColor>  · з plan.md</Text> : ticket?.acSource === 'verify' ? <Text dimColor>  · з verify.md</Text> : null}
              {isUkBusy && !isOriginal ? <Text dimColor>{`  ${spin} перекладаю`}</Text> : null}
            </Text>
           </Box>
            <Button key="ac-lang" plain dimColor hotkey="e" label={isOriginal ? 'українською' : 'оригінал'} hover={{ bold: true }} onPress={() => update($, originalAtom, v => !v)} />
          </Box>
          {/* Where the files disagree: the ticks above are only as true as these are few. */}
          {acFindings.length > 0 ? (
            <Box key="ac-lint" flexDirection="column" paddingLeft={2}>
              <Text wrap="truncate-end" color="yellow">
                {`⚠ розбіжностей ${acFindings.length}: `}
                <Text dimColor>{`bash .claude/scripts/ac-status.sh ${ticket?.key ?? ''}`}</Text>
              </Text>
              {(isAcFolded ? acFindings.slice(0, 1) : acFindings.slice(0, 4)).map((f, i) => (
                <Text key={`acl:${i}`} wrap="truncate-end" color="yellow" dimColor>{`  · ${f.text}`}</Text>
              ))}
              {!isAcFolded && acFindings.length > 4 ? <Text dimColor>{`  · ще ${acFindings.length - 4}`}</Text> : null}
            </Box>
          ) : null}
          {/* Owed by the next verify round, not a disagreement: one calm line with the scenarios by name — never a
              warning, never the files' jargon. The rows themselves wear ◌ «наступний раунд» in the tree below. */}
          {acPending.length > 0 ? (
            <Box key="ac-pending" flexDirection="column" paddingLeft={2}>
              <Text wrap="truncate-end" color="cyan" dimColor>
                {pendingNew.length > 0
                  ? `◌ ${uk(pendingNew.length, 'новий сценарій', 'нові сценарії', 'нових сценаріїв')} — перевірить наступний раунд`
                  : `◌ чекає перевірки ${acPending.length}`}
                <Text dimColor>{pendingOther.length > 0 && pendingNew.length > 0 ? `, ще ${pendingOther.length} рядк. до перейменування` : ''}</Text>
                <Text dimColor>{' · не помилка'}</Text>
              </Text>
              {isAcFolded ? null : pendingNew.slice(0, 4).map((f, i) => (
                <Text key={`acp:${i}`} wrap="truncate-end" dimColor>
                  {'    '}
                  {kindTag(f.route ?? '')}
                  {plain(tr(f.scenario ?? f.text))}
                </Text>
              ))}
              {isAcFolded ? null : pendingOther.slice(0, Math.max(0, 4 - pendingNew.length)).map((f, i) => (
                <Text key={`aco:${i}`} wrap="truncate-end" color="cyan" dimColor>{`    · ${f.text}`}</Text>
              ))}
              {!isAcFolded && acPending.length > 4 ? <Text dimColor>{`    · ще ${acPending.length - 4}`}</Text> : null}
            </Box>
          ) : null}
          {isAcFolded ? null : (
            <Box key="ac-body" flexDirection="column" paddingLeft={2}>
              {/* The ticket's order, top to bottom: a criterion the plan leaves keeps its place. */}
              {acs.map(acRow)}
              {/* The criteria no scenario covers, named once instead of under each of them. */}
              {uncovered.length > 0 ? (
                <Text wrap="wrap" color="yellow" dimColor>
                  {`  ? ${uk(uncovered.length, 'критерій', 'критерії', 'критеріїв')} без жодного сценарію — питання до плану`}
                </Text>
              ) : null}
              {extras.length > 0 ? groupHead('extra', 'Поза AC', extras, 'cyan') : null}
              {extras.length > 0 && !acGroupsFolded.includes('extra') ? <Box key="acg-extra" flexDirection="column" paddingLeft={2}>{extras.map(extraRow)}</Box> : null}
            </Box>
          )}
        </Box>
      )

    // ── «Історія»: what we shipped before, what came back, what the system learned ──
    // Hidden with nothing to show; folded to one line, amber while a return waits for /dev-retro.
    const history = ticket?.history ?? null
    const isHistoryOpen = (await read($, historyOpenAtom)) ?? false
    const openCount = openReturns(history).length
    const historyBlock =
      history === null || ticket === null ? null : (
        <Box flexDirection="column" paddingX={1} marginTop={1}>
          <Box key="history-head" flexDirection="row" hover={{ backgroundColor: HOVER_BG }} columnGap={1}>
            <Text>{isHistoryOpen ? '▾' : '▸'}</Text>
            <Button key="history-fold" plain hotkey="h" label="Історія" hover={{ bold: true }} onPress={() => update($, historyOpenAtom, v => !(v ?? false))} />
            <Text wrap="truncate-end" color={openCount > 0 ? 'yellow' : undefined} dimColor={openCount === 0}>{`  ${historySummary(history)}`}</Text>
          </Box>
          {isHistoryOpen ? (
            <Box key="history-body" flexDirection="column" paddingLeft={2}>
              {history.rounds.map(r => (
                <Text key={`hr:${r.name}`} wrap="truncate-end" dimColor>{roundLine(r)}</Text>
              ))}
              {history.returns.map(r => (
                <Box key={`hret:${r.id}`} flexDirection="column">
                  <Text wrap="truncate-end">
                    <Text>{`${returnDot(r.status)} `}</Text>
                    <Text bold={r.status === 'open'} color={r.status === 'open' ? 'yellow' : undefined}>{r.id}</Text>
                    <Text dimColor>{`  ${r.date} · ${sourceWord(r.source)}${r.by !== '' && r.by !== '—' ? ` · ${r.by}` : ''}  `}</Text>
                    <Text dimColor={r.status !== 'open'}>{r.text}</Text>
                  </Text>
                  {r.status === 'open' ? (
                    <Text wrap="truncate-end">
                      <Text dimColor>{'   розібрати: '}</Text>
                      <Text color={KW.command}>{`/dev-retro ${ticket.key}`}</Text>
                    </Text>
                  ) : null}
                </Box>
              ))}
              {history.retros.flatMap(t =>
                t.escapes.length === 0
                  ? [<Text key={`hrt:${t.name}`} wrap="truncate-end" dimColor>{`${t.name} · ${t.verdict === 'not-ours' ? 'не наше' : 'без втеч'}`}</Text>]
                  : t.escapes.map((e, i) => (
                      <Text key={`hrt:${t.name}:${i}`} wrap="truncate-end">
                        <Text dimColor>{`${t.name} · `}</Text>
                        <Text color="yellow">{e.step}</Text>
                        <Text dimColor>{` — ${e.text}`}</Text>
                      </Text>
                    )),
              )}
              {history.lessons.map(l => (
                <Text key={`hl:${l.id}`} wrap="truncate-end">
                  <Text color={KW.key}>{l.id}</Text>
                  <Text dimColor>{` · ${l.step} — `}</Text>
                  <Text>{l.lesson}</Text>
                </Text>
              ))}
            </Box>
          ) : null}
        </Box>
      )

    // ── «Події»: what the session told the person, so a toast they missed is still here ──
    const notes = (await read($, notesAtom)) ?? []
    const hhmm = (ms: number) => {
      const d = new Date(ms)
      return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`
    }
    const NOTE_COLOR: Record<NoteLevel, string | undefined> = { gate: 'yellow', red: 'red', amber: 'yellow', green: 'green' }
    const isFeedOpen = (await read($, feedOpenAtom)) ?? false
    const isQuietNote = (n: Note) => now - n.at > 10 * 60_000 || n.isDone === true
    const latest = notes[0]
    const noteTag = (n: Note) => (n.isDone === true ? '✓ відповів' : n.key !== '' && n.key !== ticket?.key ? n.key : '')
    const feedBlock =
      notes.length === 0 ? null : (
        <Box flexDirection="column" paddingX={1} marginTop={1}>
          <Box key="feed-head" flexDirection="row" hover={{ backgroundColor: HOVER_BG }} columnGap={1}>
            <Text>{isFeedOpen ? '▾' : '▸'}</Text>
            <Button key="feed-fold" plain hotkey="v" label="Події" hover={{ bold: true }} onPress={() => update($, feedOpenAtom, v => !(v ?? false))} />
            {/* Folded: the latest event on the same line, so a red run is not hidden behind the fold. */}
            {isFeedOpen || latest === undefined ? (
              <Text dimColor>{`  ${Math.min(notes.length, 5)}`}</Text>
            ) : (
              <Text wrap="truncate-end">
                <Text dimColor>{`  ${hhmm(latest.at)}  `}</Text>
                <Text>{`${DOT[latest.level]} `}</Text>
                <Text dimColor={isQuietNote(latest)} color={isQuietNote(latest) ? undefined : NOTE_COLOR[latest.level]}>{latest.title ?? latest.text ?? ''}</Text>
                {noteTag(latest) !== '' ? <Text dimColor color={latest.isDone === true ? 'green' : KW.key}>{`  ${noteTag(latest)}`}</Text> : null}
              </Text>
            )}
          </Box>
          <Box key="feed-body" flexDirection="column" paddingLeft={2}>
          {(isFeedOpen ? notes.slice(0, 5) : []).map(n => {
            // A note from before titles has its one line.
            const title = n.title ?? n.text ?? ''
            const detail = (n.lines ?? []).filter(l => l !== '')
            const isQuiet = isQuietNote(n)
            const tag = noteTag(n)
            return (
              <Box key={`note:${n.at}:${title}`} flexDirection="column" marginTop={1}>
                {row(
                  `noteh:${n.at}`,
                  <Text wrap="truncate-end">
                    <Text dimColor>{`${hhmm(n.at)}  `}</Text>
                    <Text>{`${DOT[n.level]} `}</Text>
                    <Text bold={!isQuiet} dimColor={isQuiet} color={isQuiet ? undefined : NOTE_COLOR[n.level]}>{title}</Text>
                  </Text>,
                  tag === '' ? null : <Text dimColor color={n.isDone === true ? 'green' : KW.key}>{tag}</Text>,
                )}
                {detail.slice(0, isQuiet ? 1 : 3).map((l, i) => (
                  <Text key={`notel:${n.at}:${i}`} wrap="truncate-end" dimColor>{`         ${l}`}</Text>
                ))}
              </Box>
            )
          })}
          </Box>
        </Box>
      )

    const baseWord = <Text dimColor>{base === 'head' ? 'незакомічене' : 'уся гілка'}</Text>

    // Where the branch stands against origin: unpushed commits, and main moving on (a rebase before the push).
    const gs = ticket?.git ?? null
    const gitWords =
      gs === null ? null : (
        <Text wrap="truncate-end">
          {gs.unpushed === null ? (
            gs.ahead > 0 ? <Text color="yellow"><Text bold>{gs.ahead}</Text> не на origin</Text> : <Text dimColor>не на origin</Text>
          ) : gs.unpushed > 0 ? (
            <Text color="yellow"><Text bold>{gs.unpushed}</Text> не запушено</Text>
          ) : (
            <Text dimColor>запушено</Text>
          )}
          {gs.behind > 0 ? <Text><Text dimColor>{'  ·  '}</Text><Text color={KW.branch}>main</Text><Text bold color="yellow">{` +${gs.behind}`}</Text></Text> : null}
        </Text>
      )
    const identity =
      ticket === null ? (
        <Box flexDirection="column" borderStyle="round" borderColor={isRunning ? (tick.frame % 8 < 4 ? 'cyan' : 'blue') : 'gray'} paddingX={1}>
          <Box flexDirection="row" justifyContent="space-between">
            <Text bold color="cyan">{label(repo)}</Text>
            {baseWord}
          </Box>
          <Text wrap="truncate-middle"><Text dimColor>⎇ </Text><Text color={KW.branch}>{snap.branch}</Text></Text>
        </Box>
      ) : (
        // Three rows: who and where on the board · what · which branch.
        <Box flexDirection="column" borderStyle="round" borderColor={ticket.phase?.isGate ? 'yellow' : isRunning ? (tick.frame % 8 < 4 ? 'cyan' : 'blue') : 'gray'} paddingX={1}>
          <Box flexDirection="row" justifyContent="space-between">
            <Text wrap="truncate-end">
              <Text bold color="cyan">{ticket.key}</Text>
              <Text dimColor>  ·  </Text>
              {phase}
            </Text>
            {snap.repo !== '' ? baseWord : null}
          </Box>
          {ticket.title !== '' ? <Text wrap="wrap">{tr(ticket.title)}</Text> : null}
          {snap.repo === '' ? (
            <Text dimColor>worktree ще нема</Text>
          ) : (
            <Box flexDirection="row" justifyContent="space-between" columnGap={2}>
              <Text wrap="truncate-middle"><Text dimColor>⎇ </Text><Text color={KW.branch}>{snap.branch}</Text></Text>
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
            <Text color="green" dimColor>✓ зливається в dev без конфліктів</Text>
          ) : (
            <Text color="magenta">≠ <Text bold>{conflicts.length}</Text> {uk(conflicts.length, 'файл конфліктує', 'файли конфліктують', 'файлів конфліктують').replace(/^\d+ /, '')} з <Text color={KW.branch}>dev</Text></Text>
          )}
          {conflictsElsewhere > 0 ? <Text dimColor>  (+{conflictsElsewhere} поза диффом)</Text> : null}
          {fetched !== null ? <Text><Text dimColor>{'  ·  '}</Text><Text color={KW.branch}>origin/dev</Text><Text dimColor>{` оновлено ${ago(snap.at - fetched)} тому`}</Text></Text> : null}
        </Text>
      )

    const GATE_COLOR = { ok: 'green', amber: 'yellow', red: 'red', dim: undefined } as const
    const VERDICT_WORD = new Map([['PASS', 'пройшла'], ['FAIL', 'не пройшла'], ['PARTIAL-PASS', 'пройшла частково'], ['PARTIAL', 'частково']])
    // «Підсумок» is a column of named rows: the name dim on the left, its facts on the right.
    const LABEL_W = 12
    const field = (key: string, label: string, lines: RenderChildren[]) => {
      const shown = lines.filter(l => l !== null && l !== undefined && l !== false)
      return shown.length === 0 ? null : (
        <Box key={`sum:${key}`} flexDirection="column" paddingLeft={2}>
          {shown.map((l, i) => (
            <Text key={`sum:${key}:${i}`} wrap="truncate-end">
              <Text dimColor>{(i === 0 ? label : '').padEnd(LABEL_W)}</Text>
              {l}
            </Text>
          ))}
        </Box>
      )
    }
    const joined = (parts: RenderChildren[]) =>
      parts.filter(p => p !== null).flatMap((x, i) => (i === 0 ? [x] : [<Text key={`sep:${i}`} dimColor> · </Text>, x]))
    // What this phase's gate is deciding: open questions · the fix round · the verify verdict · review counts.
    // The worst part colours the dot, so the row reads at a glance.
    // `?? []`: a snapshot kept from an older module across a reload has no gate yet.
    const gateParts = ticket?.gate ?? []
    const gateWorst = gateParts.some(p => p.level === 'red') ? 'red' : gateParts.some(p => p.level === 'amber') ? 'amber' : gateParts.some(p => p.level === 'ok') ? 'ok' : 'dim'
    const gateLine = field('gate', 'Етап', [
      gateParts.length === 0 ? null : (
        <Text>
          <Text color={GATE_COLOR[gateWorst]} dimColor={gateWorst === 'dim'}>● </Text>
          {joined(
            gateParts.map((part, i) => (
              <Text key={`g:${i}`} color={GATE_COLOR[part.level]} dimColor={part.level === 'dim'} bold={VERDICT_WORD.has(part.text)}>
                {VERDICT_WORD.get(part.text) ?? part.text}
              </Text>
            )),
          )}
        </Text>
      ),
    ])
    // The findings the gate is about, and how many name a file the diff does not touch.
    const findings = ticket?.findings ?? []
    const findingsBlocking = findings.filter(f => f.level === 'red').length
    const findingsLine = field('findings', 'Зауваження', [
      findings.length === 0 ? null : (
        <Text>
          {joined([
            <Text key="fa" bold color={findingsBlocking > 0 ? 'red' : 'yellow'}>{uk(findings.length, 'пункт', 'пункти', 'пунктів')}</Text>,
            findingsBlocking > 0 ? <Text key="fb" color="red">{`${findingsBlocking} блокує`}</Text> : null,
            ticket?.findingsFrom ? <Text key="ff" dimColor>{ticket.findingsFrom}</Text> : null,
            findingsElsewhere > 0 ? <Text key="fe" dimColor>{`${findingsElsewhere} у файлах поза диффом`}</Text> : null,
          ])}
        </Text>
      ),
    ])

    // Before Workspace there is no code yet: the card, the gate and where the diff will come from.
    if (snap.repo === '' && ticket !== null) {
      return (
        <Box flexDirection="column">
          {identity}
          {links}
          {activity}
          {criteriaBlock}
          {historyBlock}
          {feedBlock}
          <Box flexDirection="column" paddingX={1} marginTop={1}>
            {gateLine === null ? null : <Text bold>Підсумок</Text>}
            {gateLine}
            <Text>
              <Text dimColor>Дифф з'явиться тут, щойно </Text>
              <Text color={KW.command}>/dev-workspace {ticket.key}</Text>
              <Text dimColor> створить worktree.</Text>
            </Text>
          </Box>
          <Box flexDirection="row" marginTop={1}>
            {action('refresh', 'оновити', () => refresh($), 'r')}
          </Box>
        </Box>
      )
    }

    // The tests' share of the diff, so «+1046» says how much of it is code.
    const isTestFile = (p: string) => /\.(spec|test)\.[cm]?[jt]sx?$/.test(p) || p.startsWith('.claude/e2e/')
    const testFiles = snap.files.filter(f => isTestFile(f.path))
    const testAdded = testFiles.reduce((n, f) => n + f.added, 0)
    const codeLine = field('code', 'Код', [
      <Text>
        <Text bold>{uk(snap.files.length, 'файл', 'файли', 'файлів')}</Text>
        {'   '}
        <Text color="green">+{added}</Text> <Text color="red">−{removed}</Text>
        {'   '}
        {bar(ratioBar(added, removed, Math.min(24, Math.max(8, width - 46))), '▬')}
      </Text>,
      <Text>
        {joined(
          (
            [
              [counts.M, 'змінено', 'yellow'],
              [counts.A + counts['?'], 'нових', 'green'],
              [counts.D, 'видалено', 'red'],
            ] as const
          )
            .filter(([n]) => n > 0)
            .map(([n, word, color]) => (
              <Text key={`cnt:${word}`}>
                <Text bold color={color}>{n}</Text>
                <Text dimColor>{` ${word}`}</Text>
              </Text>
            )),
        )}
        {counts.M + counts.A + counts['?'] + counts.D === 0 ? <Text dimColor>чисто</Text> : null}
        {snap.error !== '' ? <Text dimColor>{` · ${snap.error}`}</Text> : null}
      </Text>,
      testFiles.length === 0 || testFiles.length === snap.files.length ? null : (
        <Text dimColor>
          {`з них тести: ${uk(testFiles.length, 'файл', 'файли', 'файлів')} +${testAdded} · код: ${uk(snap.files.length - testFiles.length, 'файл', 'файли', 'файлів')} +${added - testAdded}`}
        </Text>
      ),
    ])

    // What the implement gate judges: is every file in the plan, is every RED spec as frozen?
    const SHOWN = 3
    const outside = snap.files.filter(f => flags.get(f.path)?.kind === 'outside').map(f => baseName(f.path))
    const scopeLine =
      ticket === null || (ticket.scope === null && ticket.specs.length === 0)
        ? null
        : field('scope', 'План', [
            ticket.scope === null ? (
              <Text dimColor>plan.md нема — нема з чим звірити</Text>
            ) : outside.length === 0 ? (
              <Text color="green">✓ <Text dimColor>усі файли названі в плані</Text></Text>
            ) : (
              <Text>
                <Text color="yellow">▲ <Text bold>{outside.length}</Text> поза планом</Text>
                <Text dimColor>{`: ${outside.slice(0, SHOWN).join(', ')}${outside.length > SHOWN ? ` +${outside.length - SHOWN}` : ''}`}</Text>
              </Text>
            ),
          ])
    // Each RED spec that moved against its frozen copy, by name and what spec-tamper said.
    const movedSpecs = (ticket?.specs ?? []).filter(s => s.level !== 'ok')
    const specsLine =
      ticket === null || ticket.specs.length === 0
        ? null
        : field('specs', 'RED-спеки', [
            movedSpecs.length === 0 ? <Text color="green">✓ <Text dimColor>{`${uk(ticket.specs.length, 'спек', 'спеки', 'спеків')} — жоден не переписано`}</Text></Text> : null,
            ...movedSpecs.slice(0, SHOWN).map(s => (
              <Text key={`spec:${s.path}`}>
                <Text color={s.level === 'red' ? 'red' : 'yellow'}>{s.level === 'red' ? '✗ ' : '~ '}</Text>
                <Text>{baseName(s.path)}</Text>
                <Text color={s.level === 'red' ? 'red' : 'yellow'}>{`  ${s.level === 'red' ? 'переписано' : 'змінено'}`}</Text>
                {s.note !== '' ? <Text dimColor>{` — ${s.note}`}</Text> : null}
              </Text>
            )),
            movedSpecs.length > SHOWN ? <Text dimColor>{`+${movedSpecs.length - SHOWN} ще${isFiltered ? '' : ' — f покаже лише позначені'}`}</Text> : null,
          ])
    const mergeLine = field('merge', 'Злиття', [conflictLine])

    const summary = (
      <Box flexDirection="column" paddingX={1} marginTop={1}>
        <Text bold>Підсумок</Text>
        {gateLine}
        {findingsLine}
        {codeLine}
        {scopeLine}
        {specsLine}
        {mergeLine}
      </Box>
    )
    const card = (
      <Box flexDirection="column">
        {identity}
        {links}
        {activity}
        {criteriaBlock}
        {historyBlock}
        {feedBlock}
        {summary}
      </Box>
    )

    const toolbar = (extra: RenderChildren) => (
      <Box flexDirection="column" marginTop={1}>
        <Box flexDirection="row" flexWrap="wrap" columnGap={2}>
          {action('base', base === 'head' ? 'з HEAD' : 'з main', () => toggleBase($), 'b')}
          {action('refresh', 'оновити', () => refresh($), 'r')}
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
          <Text>
            <Text bold>{` ${files.length}`}</Text>
            <Text color="green" dimColor={a === 0}>{`  +${a}`}</Text>
            <Text color="red" dimColor={r === 0}>{` −${r}`}</Text>
          </Text>
        </Box>
      )
    }

    const open = snap.files.find(f => f.path === selected)
    if (open !== undefined) {
      const at = lay.order.indexOf(open.path) + 1
      const cut = open.path.lastIndexOf('/') + 1
      const nav = (suffix: string, withKeys: boolean) => (
        <Box flexDirection="row" flexWrap="wrap" columnGap={2} marginTop={1}>
          {action(`list${suffix}`, '← до списку', () => closeFile($), withKeys ? 'l' : undefined)}
          {action(`prev${suffix}`, '‹ попередній', () => stepFile($, -1), withKeys ? 'p' : undefined)}
          {action(`next${suffix}`, 'наступний ›', () => stepFile($, 1), withKeys ? 'n' : undefined)}
          <Text dimColor>
            {at} з {lay.order.length}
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
              {action('ide', 'відкрити у WebStorm', () => openInIde($, repo, open), 'o')}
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
          action('all', isAllOpen ? 'лише список' : 'усі диффи', () => update($, showAllAtom, () => !isAllOpen), 'a'),
          flags.size > 0
            ? action('flagged', isFiltered ? 'усі файли' : `лише позначені (${flags.size})`, () => update($, flaggedOnlyAtom, v => !v), 'f')
            : null,
        ])}
        {lay.prefix !== '' ? <Text dimColor wrap="truncate-start">  {lay.prefix}</Text> : null}
        {lay.groups.map((g, i) => {
          // A blank row between groups: a folder row never touches the last file above it.
          if (g.dir === '') return <Box flexDirection="column" marginTop={i === 0 ? 0 : 1}>{g.files.map(f => fileRow(f, 2, baseName(f.path)))}</Box>
          const isOpen = !collapsed.includes(g.dir)
          return (
            <Box flexDirection="column" marginTop={i === 0 ? 0 : 1}>
              {groupRow(`d:${g.dir}`, g.dir === ROOT ? '/ корінь репо' : `${g.dir}/`, g.files, isOpen, () => toggleDir($, g.dir))}
              {isOpen ? g.files.map(f => fileRow(f, 4, baseName(f.path))) : null}
            </Box>
          )
        })}
        {lay.noise.length > 0 ? (
          <Box flexDirection="column" marginTop={1}>
            {groupRow('noise', 'lock і згенероване', lay.noise, showNoise, () => update($, showNoiseAtom, v => !v), 'g')}
            {showNoise ? lay.noise.map(f => fileRow(f, 4, f.path)) : null}
          </Box>
        ) : null}
        {isFiltered ? <Text dimColor>  показано {flags.size} позначених з {snap.files.length} · f покаже всі</Text> : null}
        {snap.files.length === 0 ? (
          <Text dimColor>
            {'  '}Змін нема {base === 'head' ? 'з останнього коміту' : <Text>відносно <Text color={KW.branch} dimColor={false}>origin/main</Text></Text>}.
          </Text>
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
        <Text>
          <Text dimColor>{'  '}клік по файлу чи папці · </Text>
          <Text color={KW.command}>n p</Text>
          <Text dimColor> гортати файли · </Text>
          <Text color={KW.command}>ctrl+x tab</Text>
          <Text dimColor> віддає клавіші панелі</Text>
          {snap.files.some(isLarge) ? <Text dimColor>{` · ${LARGE}+ змінених рядків заповнюють усю смужку`}</Text> : null}
        </Text>
      </Box>
    )
  })
}
