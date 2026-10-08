import type { NoteLevel, NoteMode, Run } from '../types'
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

/** `🔴 ISTL-7 · e2e coupon-club: 2 впало · Mobile bottom bar · 1:19` */
export const toastLine = (level: NoteLevel, key: string, text: string) => `${DOT[level]} ${key !== '' ? `${key} · ` : ''}${text}`

/** A finished run as news: its level and line; null for a run not worth telling (a short pass). */
export const runNote = (run: Run, took: number): { level: NoteLevel; text: string } | null => {
  const p = run.progress
  const failures = (p.failures ?? []).slice(0, 2)
  const names = failures.length === 0 ? '' : ` · ${failures.join(', ')}${(p.failures ?? []).length > 2 ? ' …' : ''}`
  if (run.state === 'fail' || run.state === 'timeout') {
    const what = run.state === 'timeout' ? 'тайм-аут' : p.summary !== '' ? p.summary : 'не пройшло'
    return { level: 'red', text: `${run.label}: ${what}${names} · ${clock(took)}` }
  }
  if (run.state === 'pass') return { level: 'green', text: `${run.label}: ${p.summary !== '' ? p.summary : 'пройшло'} · ${clock(took)}` }
  return null
}

/** The first line of an AskUserQuestion's last question: what the gate asks, without its report. */
export const questionLine = (input: unknown): { header: string; text: string } => {
  const qs = (input as { questions?: { header?: unknown; question?: unknown }[] } | null)?.questions ?? []
  const q = qs[qs.length - 1]
  const header = typeof q?.header === 'string' ? q.header : ''
  const lines = (typeof q?.question === 'string' ? q.question : '').split('\n').map(l => l.trim()).filter(l => l !== '')
  // A launch question opens with `KEY · what happened`; its last line is the question itself.
  const ask = lines.findLast(l => l.endsWith('?')) ?? lines[0] ?? ''
  return { header, text: ask.length > 140 ? `${ask.slice(0, 139)}…` : ask }
}

/** The line under the prompt while a question waits: `🔒 ISTL-7 чекає на тебе 12 хв · План`. */
export const waitLine = (key: string, header: string, waitedMs: number) => {
  const mins = Math.floor(waitedMs / 60_000)
  const since = mins < 1 ? 'щойно' : uk(mins, 'хвилину', 'хвилини', 'хвилин')
  return `🔒 ${key !== '' ? `${key} ` : 'Claude '}чекає на тебе${mins < 1 ? ' · ' : ' '}${since}${header !== '' ? ` · ${header}` : ''}`
}

/** The person's `/dev-diff notify <mode>`; null for anything else. */
export const parseMode = (arg: string): NoteMode | null => {
  const m = /^notify\s+(all|important|off)$/.exec(arg.trim())
  return m === null ? null : (m[1] as NoteMode)
}

export const MODE_WORD: Record<NoteMode, string> = {
  all: 'усі: важливі всюди, успішні запуски — ще й на робочий стіл, коли тебе нема',
  important: 'важливі: 🔴 і 🔒 — тостом, на робочий стіл і звуком, коли тебе нема; решта — тостом',
  off: 'вимкнено: лише стрічка «Події» в панелі',
}
