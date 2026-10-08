import type { AcItem, AcScenario, AcState } from '../types'

// The ticket's acceptance criteria as a checklist: the list comes from the ticket
// (ticket.md § Acceptance criteria) or, for a ticket without one, from the plan
// (`- AC1 «…»`); each criterion's state from the scenarios that map to it
// (scenarios.md § Spec map) and how verify judged them (verify.md, last round).

const tidy = (text: string) => text.replace(/\{\{([^}]*)\}\}/g, '$1').replace(/\s+/g, ' ').trim()

/** `### Acceptance criteria` in ticket.md: `1. text` items, a paragraph each. */
export const ticketCriteria = (ticketMd: string): { n: number; text: string }[] => {
  const at = ticketMd.search(/^### Acceptance criteria\s*$/m)
  if (at === -1) return []
  const rest = ticketMd.slice(at).split('\n').slice(1)
  const end = rest.findIndex(l => /^#{1,3} /.test(l))
  const out: { n: number; text: string }[] = []
  for (const line of end === -1 ? rest : rest.slice(0, end)) {
    const m = /^\s*(\d+)[.)]\s+(.*)$/.exec(line)
    if (m !== null) out.push({ n: Number(m[1]), text: tidy(m[2] ?? '') })
    else if (line.trim() !== '' && out.length > 0) {
      const last = out[out.length - 1]
      if (last !== undefined) last.text = tidy(`${last.text} ${line}`)
    }
  }
  return out
}

/** plan.md, when the ticket has none: `- AC1 «text» → …`. */
export const planCriteria = (planMd: string): { n: number; text: string }[] =>
  [...planMd.matchAll(/^\s*-\s*AC(\d+)\s*«([^»]+)»/gm)].map(m => ({ n: Number(m[1]), text: tidy(m[2] ?? '') }))

export type MapRow = { name: string; acs: number[]; route: string }

/** scenarios.md § Spec map: `| Requirement · Scenario | AC1, AC3 | unit | …`. */
export const specMap = (scenariosMd: string): MapRow[] => {
  const at = scenariosMd.search(/^## Spec map/m)
  if (at === -1) return []
  const rows: MapRow[] = []
  for (const line of scenariosMd.slice(at).split('\n').slice(1)) {
    if (/^#{1,2} /.test(line)) break
    const cells = line.split(/(?<!\\)\|/).map(c => c.trim())
    if (cells.length < 4 || /^-+$/.test(cells[1] ?? '') || /^Requirement/i.test(cells[1] ?? '')) continue
    const route = (cells[3] ?? '').toLowerCase()
    rows.push({
      name: cells[1] ?? '',
      acs: [...(cells[2] ?? '').matchAll(/AC\s*(\d+)/gi)].map(m => Number(m[1])),
      route: route.startsWith('unit') ? 'unit' : route.includes('e2e') ? 'e2e' : route.includes('manual') ? 'manual' : route.split(/\s/)[0] ?? '',
    })
  }
  return rows
}

export type VerifyRow = { name: string; state: AcScenario['state']; note: string }

const WORD: Record<string, AcScenario['state']> = {
  PASS: 'pass', PASSED: 'pass', FAILED: 'fail', FAIL: 'fail', PARTIAL: 'partial', SKIPPED: 'skipped', BLOCKED: 'fail',
}

const roundsOf = (verifyMd: string) => {
  const rounds = verifyMd.split(/^(?=## round \d+)/m).filter(p => p.startsWith('## round '))
  return rounds.length > 0 ? rounds : [verifyMd]
}

/**
 * verify.md § Acceptance criteria rows: `- [x] name — PASS: why` · `- ⏳ 3 name — not yet tested`.
 * Every round in order, a later round's row replacing an earlier one of the same name: a re-check
 * round may list only the rows it drove again.
 */
export const verifyRows = (verifyMd: string): VerifyRow[] => {
  const byName = new Map<string, VerifyRow>()
  for (const round of roundsOf(verifyMd)) for (const row of roundRows(round)) byName.set(scenarioKey(row.name), row)
  return [...byName.values()]
}

const roundRows = (round: string): VerifyRow[] => {
  const at = round.search(/^### Acceptance criteria/m)
  if (at === -1) return []
  const out: VerifyRow[] = []
  for (const line of round.slice(at).split('\n').slice(1)) {
    if (/^#{2,3} /.test(line)) break
    const m = /^- (?:\[([ xX])\]\s*)?((?:🟢|🔴|🟠|🟤|⏳|✅|❌|🟡)\s*)?(?:\d+\s+)?(.+?)(?:\s+—\s+(.*))?$/.exec(line)
    if (m === null) continue
    const rest = (m[4] ?? '').trim()
    const word = /^([A-Z]+)/.exec(rest)?.[1] ?? ''
    const mark = (m[2] ?? '').trim()
    const state: AcScenario['state'] =
      WORD[word] ?? (mark === '🔴' || mark === '❌' ? 'fail' : mark === '🟤' ? 'skipped' : mark === '🟠' ? 'partial'
        : m[1] === 'x' || m[1] === 'X' || mark === '🟢' || mark === '✅' ? 'pass' : 'open')
    out.push({ name: m[3] ?? '', state, note: rest.replace(/^[A-Z]+(?:\s*\([^)]*\))?\s*(?:with note)?\s*:?\s*/, '').trim() })
  }
  return out
}

// `Req · Scenario (manual)` → `scenario`: the part both files spell the same way.
const scenarioKey = (name: string) =>
  name.slice(name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').replace(/^Scenario:\s*/i, '').replace(/\s*\([^)]*\)\s*$/, '').toLowerCase().replace(/\s+/g, ' ').trim()

const STOP = new Set(['the', 'and', 'with', 'its', 'for', 'from', 'into', 'under', 'that', 'this', 'are', 'not', 'own'])
const words = (text: string) => new Set(text.toLowerCase().replace(/\([^)]*\)/g, ' ').split(/[^\p{L}\p{N}]+/u).filter(w => w.length >= 3 && !STOP.has(w)))

// Verify names its rows freely: the scenario verbatim, a shortened one, several in one row.
// Exact or contained first, else most of the scenario's words; the latest row wins.
export const matchRow = (scenario: string, rows: readonly VerifyRow[]): VerifyRow | undefined => {
  const key = scenarioKey(scenario)
  const exact = rows.filter(r => r.name === scenario || scenarioKey(r.name) === key)
  if (exact.length > 0) return exact[exact.length - 1]
  const contained = rows.filter(r => {
    const k = scenarioKey(r.name)
    return k.length >= 8 && (k.includes(key) || key.includes(k))
  })
  if (contained.length > 0) return contained[contained.length - 1]
  const mine = words(key)
  if (mine.size === 0) return undefined
  const close = rows.filter(r => {
    const theirs = words(r.name)
    return [...mine].filter(w => theirs.has(w)).length / mine.size >= 0.6
  })
  return close[close.length - 1]
}

/** verify.md's last `### Verdict:` word, PASS / FAIL, else null. */
export const lastVerdict = (verifyMd: string) => {
  const rounds = roundsOf(verifyMd)
  return /^### Verdict[^:\n]*:\s*(PASS|FAIL)/m.exec(rounds[rounds.length - 1] ?? '')?.[1] ?? null
}

const RANK: Record<AcScenario['state'], number> = { fail: 4, partial: 3, open: 2, skipped: 1, pass: 0 }

/** Every criterion with its scenarios and the state they add up to. */
export const criteria = (docs: { ticket: string; plan: string; scenarios: string; verify: string }): { items: AcItem[]; source: 'ticket' | 'plan' | 'verify' | '' } => {
  const fromTicket = ticketCriteria(docs.ticket)
  const list = fromTicket.length > 0 ? fromTicket : planCriteria(docs.plan)
  const map = specMap(docs.scenarios)
  const rows = verifyRows(docs.verify)
  if (list.length === 0) {
    // Neither the ticket nor the plan numbers its criteria: verify's own checklist is the list.
    return {
      source: rows.length > 0 ? 'verify' : '',
      items: rows.map((r, i) => {
        const state = r.state === 'open' && lastVerdict(docs.verify) === 'PASS' ? 'pass' : r.state
        return { n: i + 1, text: r.name, state, note: state === 'pass' ? '' : r.note, scenarios: [] }
      }),
    }
  }
  const source = fromTicket.length > 0 ? 'ticket' : 'plan'
  const isVerified = lastVerdict(docs.verify) === 'PASS'
  const items = list.map(({ n, text }): AcItem => {
    const scenarios: AcScenario[] = map
      .filter(row => row.acs.includes(n))
      .map(row => {
        const v = matchRow(row.name, rows)
        // A round verify called PASS settles what it did not name row by row (unit rows not
        // re-driven, rows it spelled too differently to match).
        const seen = v?.state ?? 'open'
        const state = seen === 'open' && isVerified ? 'pass' : seen
        return { name: row.name.slice(row.name.lastIndexOf(' · ') + 1).replace(/^·\s*/, ''), route: row.route, state, note: v?.note ?? '' }
      })
    let state: AcState
    if (scenarios.length === 0) state = map.length === 0 ? 'open' : 'uncovered'
    else {
      const worst = scenarios.reduce((w, s) => (RANK[s.state] > RANK[w] ? s.state : w), 'pass' as AcScenario['state'])
      state = worst === 'skipped' && scenarios.some(s => s.state === 'pass') ? 'pass' : worst
    }
    const why = scenarios.find(s => s.state === state && s.note !== '' && (state === 'fail' || state === 'partial' || state === 'skipped'))
    return { n, text, state, note: why === undefined ? '' : `${why.name}: ${why.note}`, scenarios }
  })
  return { items, source }
}
