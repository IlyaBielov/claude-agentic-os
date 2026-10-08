// «Історія»: the ticket's ledger in .claude/history/ — the rounds we shipped, the returns QA and
// teammates reported, the retros, and the lessons that apply to the ticket's capabilities.
// `scripts/history.sh show <KEY> --json` is the only reader of the ledger's files; this module only
// shapes its answer for the pane and decides when a new return is worth a notification.
import type { HistoryInfo, HistoryReturn } from '../types'
import type { NoteBody } from './notify'
import { uk } from './words'

const str = (v: unknown) => (typeof v === 'string' ? v : '')
const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0)
const list = (v: unknown): unknown[] => (Array.isArray(v) ? v : [])
const obj = (v: unknown): Record<string, unknown> => (v !== null && typeof v === 'object' ? (v as Record<string, unknown>) : {})

/** history.sh's JSON → the pane's shape; null for anything else, or a ticket with nothing to show. */
export const parseHistory = (text: string): HistoryInfo | null => {
  let raw: Record<string, unknown>
  try {
    raw = obj(JSON.parse(text))
  } catch {
    return null
  }
  if (str(raw.key) === '') return null
  const info: HistoryInfo = {
    rounds: list(raw.rounds).map(obj).map(r => ({
      name: str(r.name),
      origin: str(r.origin),
      pr: str(r.pr),
      merged: str(r.merged),
      implementRounds: num(r.implementRounds),
      verifyRuns: num(r.verifyRuns),
      verifyFails: num(r.verifyFails),
      reviewRounds: num(r.reviewRounds),
    })),
    returns: list(raw.returns).map(obj).map(r => ({
      id: str(r.id),
      date: str(r.date),
      source: str(r.source),
      by: str(r.by),
      status: str(r.status),
      text: str(r.text),
    })),
    retros: list(raw.retros).map(obj).map(t => ({
      name: str(t.name),
      verdict: str(t.verdict),
      escapes: list(t.escapes).map(obj).map(e => ({ step: str(e.step), text: str(e.text) })),
    })),
    lessons: list(raw.lessons).map(obj).map(l => ({ id: str(l.id), step: str(l.step), scope: str(l.scope), lesson: str(l.lesson) })),
  }
  return isEmpty(info) ? null : info
}

export const isEmpty = (h: HistoryInfo) => h.rounds.length + h.returns.length + h.retros.length + h.lessons.length === 0

export const openReturns = (h: HistoryInfo | null | undefined): HistoryReturn[] => (h?.returns ?? []).filter(r => r.status === 'open')

/** The dot of a return: open waits for /dev-retro, a retro analysed it, not-ours / dup closed it. */
export const returnDot = (status: string) => (status === 'open' ? '🟠' : /^retro-\d+$/.test(status) ? '🟢' : '🟤')

const SOURCE_WORD: Record<string, string> = { jira: 'Jira', slack: 'чат', dm: 'особисто', user: 'від тебе' }
export const sourceWord = (source: string) => SOURCE_WORD[source] ?? source

/** The folded line: `1 раунд · повернень 1 (відкритих 1) · уроків 2`. */
export const historySummary = (h: HistoryInfo) => {
  const open = openReturns(h).length
  return [
    h.rounds.length > 0 ? uk(h.rounds.length, 'раунд', 'раунди', 'раундів') : '',
    h.returns.length > 0 ? `повернень ${h.returns.length}${open > 0 ? ` (відкритих ${open})` : ''}` : '',
    h.retros.length > 0 ? `ретро ${h.retros.length}` : '',
    h.lessons.length > 0 ? `уроків ${h.lessons.length}` : '',
  ]
    .filter(x => x !== '')
    .join(' · ')
}

/** A round in one line: `r1 · 2026-10-08 · PR #906 · злито 2026-10-09 · implement×3 · verify ✗1/3 · review×2`. */
export const roundLine = (r: HistoryInfo['rounds'][number]) =>
  [
    r.name,
    r.origin.slice(0, 10),
    r.pr !== '' ? `PR #${r.pr}` : '',
    r.merged !== '' ? `злито ${r.merged.slice(0, 10)}` : 'ще не злито',
    `implement×${r.implementRounds}`,
    r.verifyRuns > 0 ? `verify ${r.verifyFails > 0 ? `✗${r.verifyFails}/` : '✓'}${r.verifyRuns}` : '',
    r.reviewRounds > 0 ? `review×${r.reviewRounds}` : '',
  ]
    .filter(x => x !== '')
    .join(' · ')

/**
 * The notification when the ticket came back: only when the open returns of the SAME ticket grow
 * past what this session last saw. `seen` undefined is the first look (a reload, a new session):
 * nothing to tell, the count is only remembered.
 */
export const returnNote = (seen: number | undefined, h: HistoryInfo | null | undefined, key: string): NoteBody | null => {
  const open = openReturns(h)
  if (seen === undefined || open.length <= seen) return null
  const fresh = open.slice(seen).slice(-2)
  return {
    title: open.length - seen === 1 ? 'Тікет повернули' : `Тікет повернули ${uk(open.length - seen, 'раз', 'рази', 'разів')}`,
    lines: [
      ...fresh.map(r => `${r.by !== '' && r.by !== '—' ? `${r.by} · ` : ''}${sourceWord(r.source)} — ${r.text}`),
      `Розібрати: /dev-retro ${key}`,
    ].slice(0, 3),
  }
}
