import type { AgentRun, NoteLevel, NoteMode, Run } from '../types'
import { clock } from './activity'
import { uk } from './words'

// What the session tells the person, and where. Everything goes to the pane's feed; the rest by
// how much it needs them: red (Claude waits on them, a run failed or hangs) also as a toast, a
// desktop notification with a sound when they are away, and the line under the prompt; amber as a
// toast; green as a toast in `important`, plus a desktop one for a long run in `all`.

/** Away from the terminal: no prompt, command or answer this long. */
export const AWAY_MS = 60_000
/** A run this long earns a desktop notification of its end in `all`. */
export const LONG_RUN_MS = 120_000
/** The same note again within this long is the same news. */
export const REPEAT_MS = 30_000
/** A question still unanswered is brought up again this often. */
export const REMIND_MS = 15 * 60_000
/** A subagent out of any tool this long is likely stuck. */
export const AGENT_SILENT_MS = 6 * 60_000
export const FEED_KEPT = 7

export const DOT: Record<NoteLevel, string> = { red: '🔴', amber: '🟠', green: '🟢', gate: '🔒' }

/**
 * A notification reads like a message, not a log line: a title that says what happened in plain
 * words, then at most three short lines of detail — the numbers, the names, where.
 */
export type NoteBody = { title: string; lines: string[] }

/** Where a note goes, by its level, the person's mode, and whether they are at the terminal. */
export const channels = (level: NoteLevel, mode: NoteMode, idleMs: number, tookMs = 0) => {
  const isUrgent = level === 'red' || level === 'gate'
  const isAway = idleMs >= AWAY_MS
  if (mode === 'off') return { toast: false, desktop: false, sound: false }
  return {
    toast: true,
    desktop: isAway && (isUrgent || (mode === 'all' && level === 'green' && tookMs >= LONG_RUN_MS)),
    sound: isAway && isUrgent,
  }
}

/** The toast: `🔴 ISTL-7 · Тести e2e впали`, then the detail lines under it. */
export const toastText = (level: NoteLevel, key: string, note: NoteBody) =>
  [`${DOT[level]} ${key !== '' ? `${key} · ` : ''}${note.title}`, ...note.lines].join('\n')

// What a run is, in words: fe-check's steps by what they check.
const STEP_WORD: Record<string, string> = { tsc: 'типи', lint: 'лінт', test: 'юніт-тести', fix: 'автофікс' }
const runWhat = (run: Run) => (run.kind === 'check' ? 'Перевірка коду' : run.kind === 'unit' ? 'Юніт-тести' : 'Тести e2e')
// `e2e · coupon-club-landing` → `coupon-club-landing`; fe-check's steps as words.
const runScope = (run: Run) => {
  const scope = run.label.slice(run.label.indexOf(' · ') + 3)
  if (run.kind !== 'check') return scope === run.label ? '' : scope
  return run.steps.map(s => STEP_WORD[s] ?? s).join(', ')
}
const tally = (summary: string) => summary.replace(/^не пройшло:\s*[^·]*·?\s*/, '').replace(/ · /g, ', ').trim()

/** A finished run as news; null for one not worth telling (stopped, ended without a verdict). */
export const runNote = (run: Run, took: number): ({ level: NoteLevel } & NoteBody) | null => {
  const p = run.progress
  const what = runWhat(run)
  const isPlural = run.kind !== 'check'
  const where = [runScope(run), took >= 1000 ? clock(took) : ''].filter(x => x !== '').join(' · ')
  if (run.state === 'fail') {
    // fe-check names the steps that failed: `не пройшло: test · 5 впало …`.
    const steps = (/^не пройшло:\s*([^·]*)/.exec(p.summary)?.[1] ?? '').split(/,\s*/).map(s => s.trim()).filter(s => s !== '').map(s => STEP_WORD[s] ?? s)
    const title = run.kind === 'check' && steps.length > 0 ? `${what}: не пройшли ${steps.join(', ')}` : `${what} ${isPlural ? 'впали' : 'не пройшла'}`
    const failures = p.failures ?? []
    const names = failures.length === 0 ? [] : [`Впали: ${failures.slice(0, 3).join(', ')}${failures.length > 3 ? ` і ще ${failures.length - 3}` : ''}`]
    const count = tally(p.summary)
    return { level: 'red', title, lines: [...(count !== '' ? [count] : []), ...names, where] }
  }
  if (run.state === 'timeout') {
    return { level: 'red', title: `${what}: не встигли за відведений час`, lines: [p.summary !== '' ? tally(p.summary) : 'зупинено тайм-аутом', where] }
  }
  if (run.state === 'pass') {
    const count = tally(p.summary)
    return { level: 'green', title: `${what} ${isPlural ? 'пройшли' : 'пройшла'}`, lines: [...(count !== '' && count !== 'усе зелене' ? [count] : []), where] }
  }
  return null
}

/** The first line of an AskUserQuestion's last question: what the gate asks, without its report. */
export const questionLine = (input: unknown): { header: string; text: string } => {
  const qs = (input as { questions?: { header?: unknown; question?: unknown }[] } | null)?.questions ?? []
  const q = qs[qs.length - 1]
  const header = typeof q?.header === 'string' ? q.header : ''
  const lines = (typeof q?.question === 'string' ? q.question : '').split('\n').map(l => l.trim()).filter(l => l !== '')
  // A launch question opens with `KEY · what happened`; its last line with «?» is the question itself.
  const ask = lines.findLast(l => l.endsWith('?')) ?? lines[0] ?? ''
  return { header, text: ask.length > 140 ? `${ask.slice(0, 139)}…` : ask }
}

/** Claude asks: the gate's name and its question. */
export const gateNote = (header: string, text: string, waitedMs = 0): NoteBody => ({
  title: waitedMs < 60_000 ? 'Чекаю на твоє рішення' : `Досі чекаю на твоє рішення · ${minutes(waitedMs)}`,
  lines: [text !== '' ? text : 'Відповідь — у терміналі', ...(header !== '' ? [`Крок: ${header}`] : [])],
})

const minutes = (ms: number) => uk(Math.floor(ms / 60_000), 'хвилину', 'хвилини', 'хвилин')

/** The line under the prompt while a question waits: `🔒 ISTL-7 · чекаю на твоє рішення (План) · 12 хвилин`. */
export const waitLine = (key: string, header: string, waitedMs: number) =>
  `🔒 ${key !== '' ? `${key} · ` : ''}чекаю на твоє рішення${header !== '' ? ` (${header})` : ''}${waitedMs >= 60_000 ? ` · ${minutes(waitedMs)}` : ''}`

/** A run whose log went quiet. */
export const hungRunNote = (run: Run, quietMs: number): NoteBody => ({
  title: `${runWhat(run)} не ${run.kind === 'check' ? 'подає' : 'подають'} ознак життя ${Math.floor(quietMs / 60_000)} хв`,
  lines: ['Схоже, процес завис. Подивись у панелі або перерви його (Esc).', ...(runScope(run) !== '' ? [runScope(run)] : [])],
})

/** A subagent out of any tool for long. */
export const hungAgentNote = (a: AgentRun, quietMs: number): NoteBody => ({
  title: `Агент ${a.type} мовчить ${Math.floor(quietMs / 60_000)} хв`,
  lines: [
    ...(a.description !== '' ? [`Завдання: ${a.description}`] : []),
    a.tool !== '' ? `Останнє, що робив: ${a.tool}` : 'Ще не викликав жодного інструмента',
  ],
})

export const permissionNote = (message: string): NoteBody => ({ title: 'Потрібен твій дозвіл', lines: message !== '' ? [message] : [] })

export const IDLE_NOTE: NoteBody = { title: 'Claude закінчив і чекає на тебе', lines: ['Далі — твоя команда в терміналі'] }

/** The person's `/dev-hud notify <mode>`; null for anything else. */
export const parseMode = (arg: string): NoteMode | null => {
  const m = /^notify\s+(all|important|off)$/.exec(arg.trim())
  return m === null ? null : (m[1] as NoteMode)
}

export const MODE_WORD: Record<NoteMode, string> = {
  all: 'усі: важливі всюди, успішні запуски — ще й на робочий стіл, коли тебе нема',
  important: 'важливі: 🔴 і 🔒 — тостом, на робочий стіл і звуком, коли тебе нема; решта — тостом',
  off: 'вимкнено: лише стрічка «Події» в панелі',
}
