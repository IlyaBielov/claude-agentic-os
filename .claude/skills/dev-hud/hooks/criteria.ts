import type { AcExtra, AcFate, AcFinding, AcItem, AcScenario, AcState } from '../types'

// The ticket's acceptance criteria as a checklist: the list comes from the ticket
// (ticket.md § Acceptance criteria) or, for a ticket without one, from the plan
// (`- AC1 «…»`); each criterion's state from the scenarios that map to it
// (scenarios.md § Spec map) and how verify judged them (verify.md, last round).
// Where each scenario comes from is the spec map's AC cell: `AC3` the ticket's criterion as
// written · `AC3*` our reading of it · `own` added by us · `user` the person's decision; what
// the plan does with each criterion is its `- AC3 → <fate>: …` line in plan.md § Scope.

const tidy = (text: string) => text.replace(/\{\{([^}]*)\}\}/g, '$1').replace(/\s+/g, ' ').trim()

/**
 * `### Acceptance criteria` in ticket.md (the Jira field): `1. text` items, a paragraph each; else an
 * `Acceptance criteria` line inside the description, where tickets without the field put them.
 */
export const ticketCriteria = (ticketMd: string): { n: number; text: string }[] => {
  const field = listAfter(ticketMd, /^### Acceptance criteria\s*$/m)
  return field.length > 0 ? field : listAfter(ticketMd, /^(?:#{1,4}\s*)?\**Acceptance criteria\**:?\s*$/im)
}

const listAfter = (ticketMd: string, head: RegExp): { n: number; text: string }[] => {
  const at = ticketMd.search(head)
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

/** plan.md, when the ticket has none: `- AC1 «text» → …`, else `- AC1 (text) → …`. */
export const planCriteria = (planMd: string): { n: number; text: string }[] => {
  const quoted = [...planMd.matchAll(/^\s*-\s*AC(\d+)\s*«([^»]+)»/gm)].map(m => ({ n: Number(m[1]), text: tidy(m[2] ?? '') }))
  if (quoted.length > 0) return quoted
  const glossed: { n: number; text: string }[] = []
  for (const m of planMd.matchAll(/^\s*-\s*AC(\d+)\s*\(([^\n]*?)\)\s*→/gm)) {
    const n = Number(m[1])
    if (!glossed.some(a => a.n === n)) glossed.push({ n, text: tidy(m[2] ?? '') })
  }
  return glossed
}

export type MapRow = {
  name: string
  acs: number[]
  route: string
  /** ticket: answers to the criteria in `acs` · own: we added it · user: the person decided it */
  origin: 'ticket' | 'own' | 'user'
  /** The criteria it proves in our reading (`AC3*`), not as the ticket words them. */
  readings: number[]
  /** The cell's words after ` — `: what is ours in it, the risk, the gate. */
  why: string
}

// `AC1, AC3* — 6 pages, our pick` · `own — risk: logo.png is the push icon` · `user — plan gate`.
// A row naming no criterion and no origin (a map written before the tags) is ours.
export const acCell = (cell: string): Pick<MapRow, 'acs' | 'origin' | 'readings' | 'why'> => {
  const at = cell.search(/\s+—\s+/)
  const tags = at === -1 ? cell : cell.slice(0, at)
  const why = at === -1 ? '' : cell.slice(at).replace(/^\s+—\s+/, '').trim()
  const refs = [...tags.matchAll(/AC\s*(\d+)(\*?)/gi)]
  const acs = refs.map(m => Number(m[1]))
  const readings = refs.filter(m => m[2] === '*').map(m => Number(m[1]))
  const origin = /\buser\b/i.test(tags) ? 'user' : /\bown\b/i.test(tags) || acs.length === 0 ? 'own' : 'ticket'
  return { acs: origin === 'ticket' ? acs : [], origin, readings, why }
}

/** scenarios.md § Spec map: `| Requirement · Scenario | AC1, AC3* | unit | …`. */
export const specMap = (scenariosMd: string): MapRow[] => {
  const at = scenariosMd.search(/^## Spec map/m)
  if (at === -1) return []
  const rows: MapRow[] = []
  for (const line of scenariosMd.slice(at).split('\n').slice(1)) {
    if (/^#{1,2} /.test(line)) break
    const cells = line.split(/(?<!\\)\|/).map(c => c.trim())
    if (cells.length < 4 || /^-+$/.test(cells[1] ?? '') || /^Requirement/i.test(cells[1] ?? '')) continue
    const route = (cells[3] ?? '').toLowerCase()
    // `| … | — unchanged (living spec) | — |`: context the round does not drive, no row of its own.
    if (/^[—–-]*$/.test(route)) continue
    rows.push({
      name: cells[1] ?? '',
      ...acCell(cells[2] ?? ''),
      route: route.startsWith('unit') ? 'unit' : route.includes('e2e') ? 'e2e' : route.includes('manual') ? 'manual' : route.split(/\s/)[0] ?? '',
    })
  }
  return rows
}

// What a fate's leading word says, else what its words suggest (plans written before the words).
const FATE_WORD: Record<string, AcFate> = { 'this round': 'round', later: 'later', 'post-release': 'post-release', 'every commit': 'every', 'not fe': 'not-fe', 'already true': 'already', 'already done': 'already' }
export const fateOf = (text: string): { fate: AcFate; note: string } => {
  const plain = text.replace(/\*\*/g, '').trim()
  const word = /^(this round|later|post-release|every commit|not FE|already true|already done)\b\s*[:—–-]?\s*/i.exec(plain)
  if (word !== null) return { fate: FATE_WORD[(word[1] ?? '').toLowerCase()] ?? 'round', note: plain.slice(word[0].length).trim() }
  const fate: AcFate =
    /^already\b|\balready (?:true|done|in place|shipped)\b/i.test(plain) ? 'already'
    : /post-release|after (?:the )?release|not verifiable in the dev cycle/i.test(plain) ? 'post-release'
    : /\bout of scope\b|\blater\b|\bstep \d+|\bfollow-?up\b|\bnext round\b|\bdeferred\b/i.test(plain) ? 'later'
    : /\bevery commit\b|\bnot a scenario\b|\blint-parity\b|\bfull suite\b/i.test(plain) ? 'every'
    : /\bnot (?:an? )?FE\b|\b(?:BE|backend) owns\b/i.test(plain) ? 'not-fe'
    : 'round'
  return { fate, note: plain }
}

// ` (51 MB → ~10 MB; …) → commit 1` → ` → commit 1`: a criterion's gloss may hold an arrow of its own.
const afterGloss = (text: string) => {
  const t = text.trimStart()
  const close = t.startsWith('(') ? ')' : t.startsWith('«') ? '»' : ''
  if (close === '') return t
  let depth = 0
  for (let i = 0; i < t.length; i++) {
    if (t[i] === t[0] && close === ')') depth++
    else if (t[i] === close && (close !== ')' || --depth === 0)) return t.slice(i + 1).trimStart()
  }
  return t
}

/** plan.md § Scope: `- AC3 → post-release: …`, `- AC8–AC10 (…) → step 5, out of scope`, `- AC7, AC8 → already true` — the first line per criterion. */
export const planFates = (planMd: string): Map<number, { fate: AcFate; note: string }> => {
  const out = new Map<number, { fate: AcFate; note: string }>()
  const at = planMd.search(/^### Scope\s*$/m)
  if (at === -1) return out
  const lines = planMd.slice(at).split('\n').slice(1)
  const end = lines.findIndex(l => /^#{1,3} /.test(l))
  for (const line of end === -1 ? lines : lines.slice(0, end)) {
    const m = /^\s*-\s*(AC\s*\d+(?:\s*[–—-]\s*(?:AC\s*)?\d+)?(?:\s*,\s*AC\s*\d+(?:\s*[–—-]\s*(?:AC\s*)?\d+)?)*)(.*)$/.exec(line)
    if (m === null) continue
    const rest = afterGloss(m[2] ?? '')
    if (!rest.startsWith('→')) continue
    for (const part of (m[1] ?? '').split(',')) {
      const [first, end] = [...part.matchAll(/\d+/g)].map(d => Number(d[0]))
      if (first === undefined) continue
      const last = end ?? first
      for (let n = first; n <= last && n - first < 50; n++) if (!out.has(n)) out.set(n, fateOf(rest.slice(1)))
    }
  }
  return out
}

export type VerifyRow = {
  name: string
  state: AcScenario['state']
  note: string
  round?: number
  /** Every name the row went by: verify spells a carried row shorter each round. */
  aliases?: string[]
  /** `(AC6)` in a row's name: the criterion it says it proves. */
  acs?: number[]
}

const WORD: Record<string, AcScenario['state']> = {
  PASS: 'pass', PASSED: 'pass', FAILED: 'fail', FAIL: 'fail', PARTIAL: 'partial', SKIPPED: 'skipped', BLOCKED: 'fail',
}

const roundsOf = (verifyMd: string) => {
  const rounds = verifyMd.split(/^(?=## round \d+)/m).filter(p => p.startsWith('## round '))
  return rounds.length > 0 ? rounds : [verifyMd]
}

// `R7 verify·manual (AC6) prod build`: verify's own row id, the route, the criterion — not the name.
const ROW_ID = /^R(\d+)\b[\s:.]*/
const CARRIED = /^R\d+(?:\s*(?:,|and|&)\s*R\d+)+$/i
// Two spellings of one check: the same key, one inside the other, or most of the shorter one's words.
const sameCheck = (a: string, b: string) => {
  const [ka, kb] = [scenarioKey(a), scenarioKey(b)]
  if (ka === kb || (Math.min(ka.length, kb.length) >= 8 && (ka.includes(kb) || kb.includes(ka)))) return true
  const [wa, wb] = [words(ka), words(kb)]
  const shared = [...wa].filter(w => wb.has(w)).length
  return shared >= 2 && shared / Math.min(wa.size, wb.size) >= 0.5
}
const bareName = (name: string) => name.replace(ROW_ID, '').replace(/^verify·\w+\s+/i, '').replace(/\s*\(\s*AC\s*\d+\s*\)/gi, '').trim()

/**
 * verify.md § Acceptance criteria rows: `- [x] name — PASS: why` · `- ⏳ 3 name — not yet tested`.
 * Every round in order, a later round's row replacing an earlier one of the same name, or of the
 * same `R<n>` id however the round spelled it: a re-check round may list only the rows it drove
 * again, shorten their names, or carry several at once (`- [x] R1, R2, R5 — PASS (carried)`).
 */
export const verifyRows = (verifyMd: string): VerifyRow[] => {
  const byKey = new Map<string, VerifyRow>()
  // `R7` → the key of the row it last named: an id joins an earlier row only while the names agree,
  // so a round that renumbered its checklist never hands one scenario's verdict to another
  const byId = new Map<string, string>()
  roundsOf(verifyMd).forEach((round, i) => {
    for (const row of roundRows(round)) {
      const named = row.name.trim()
      if (CARRIED.test(named)) {
        for (const id of named.match(/\d+/g) ?? []) {
          const key = byId.get(id)
          const was = key === undefined ? undefined : byKey.get(key)
          if (key !== undefined && was !== undefined) byKey.set(key, { ...was, state: row.state, note: row.note, round: i })
        }
        continue
      }
      const id = ROW_ID.exec(named)?.[1]
      const acs = [...named.matchAll(/\(\s*AC\s*(\d+)\s*\)/gi)].map(m => Number(m[1]))
      const name = bareName(named)
      const prior = id === undefined ? undefined : byId.get(id)
      const priorRow = prior === undefined ? undefined : byKey.get(prior)
      const key = id === undefined ? scenarioKey(name)
        : prior !== undefined && priorRow !== undefined && [priorRow.name, ...(priorRow.aliases ?? [])].some(n => sameCheck(n, name)) ? prior
        : `R${id}#${i}`
      if (id !== undefined) byId.set(id, key)
      const was = byKey.get(key)
      byKey.set(key, {
        ...row,
        name,
        round: i,
        aliases: [...new Set([...(was?.aliases ?? []), name])],
        acs: [...new Set([...(was?.acs ?? []), ...acs])],
      })
    }
  })
  return [...byKey.values()]
}

// A section of rows: `### Acceptance criteria`, or the `#### Verdicts (supersede the ⏳ list above)` verify
// appends after its e2e run; never the `### Verdict: PASS` line itself.
const isRowsHead = (title: string) => /acceptance criteria|verdicts?/i.test(title) && !/^verdict[^:]*:/i.test(title)

const roundRows = (round: string): VerifyRow[] => {
  const out: VerifyRow[] = []
  // A row's number: a later row with the same one (the verdict for a ⏳ row) takes its place.
  const at = new Map<string, number>()
  let isSection = false
  let isRows = false
  for (const line of round.split('\n')) {
    const h = /^(#{2,4}) (.*)$/.exec(line)
    if (h !== null) {
      const isMatch = isRowsHead(h[2] ?? '')
      // a #### under a rows section stays in it
      if ((h[1] ?? '').length < 4) isSection = isMatch
      isRows = isMatch || ((h[1] ?? '').length === 4 && isSection)
      continue
    }
    if (!isRows) continue
    const m = /^- (?:\[([ xX])\]\s*)?((?:🟢|🔴|🟠|🟤|⏳|✅|❌|🟡)\s*)?(?:(\d+)\s+)?(.+?)(?:\s+—\s+(.*))?$/.exec(line)
    if (m === null) continue
    const rest = (m[5] ?? '').trim()
    const word = /^([A-Z]+)/.exec(rest)?.[1] ?? ''
    const mark = (m[2] ?? '').trim()
    const state: AcScenario['state'] =
      WORD[word] ?? (mark === '🔴' || mark === '❌' ? 'fail' : mark === '🟤' ? 'skipped' : mark === '🟠' ? 'partial'
        : m[1] === 'x' || m[1] === 'X' || mark === '🟢' || mark === '✅' ? 'pass' : 'open')
    const row = { name: m[4] ?? '', state, note: rest.replace(/^[A-Z]+(?:\s*\([^)]*\))?\s*(?:with note)?\s*:?\s*/, '').trim() }
    const n = m[3]
    const was = n === undefined ? undefined : at.get(n)
    if (was !== undefined) out[was] = row
    else {
      if (n !== undefined) at.set(n, out.length)
      out.push(row)
    }
  }
  return out
}

// `Req · Scenario (manual)` → `scenario`: the part both files spell the same way.
const scenarioKey = (name: string) =>
  name.slice(name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').replace(/^Scenario:\s*/i, '').replace(/\s*\([^)]*\)\s*$/, '').toLowerCase().replace(/\s+/g, ' ').trim()

const STOP = new Set(['the', 'and', 'with', 'its', 'for', 'from', 'into', 'under', 'that', 'this', 'are', 'not', 'own'])
const words = (text: string) => new Set(text.toLowerCase().replace(/\([^)]*\)/g, ' ').split(/[^\p{L}\p{N}]+/u).filter(w => w.length >= 3 && !STOP.has(w)))

// Verify names its rows freely: the scenario verbatim, a shortened one, several in one row.
// Exact or contained first, else most of the scenario's words (3 at least); the latest row wins.
// A row that names another scenario of the map is that one's, never a near miss of this one.
export const matchRow = (scenario: string, rows: readonly VerifyRow[], scenarios: readonly string[] = []): VerifyRow | undefined =>
  matchHow(scenario, rows, scenarios)?.row

/** matchRow, and whether verify named the scenario itself (`exact`) or the row was found by its words. */
export const matchHow = (scenario: string, rows: readonly VerifyRow[], scenarios: readonly string[] = []): { row: VerifyRow; exact: boolean } | undefined => {
  const key = scenarioKey(scenario)
  const namesOf = (r: VerifyRow) => [r.name, ...(r.aliases ?? [])]
  const exact = rows.filter(r => namesOf(r).some(n => n === scenario || scenarioKey(n) === key))
  const exactRow = exact[exact.length - 1]
  if (exactRow !== undefined) return { row: exactRow, exact: true }
  const loose = looseRow(key, rows, scenarios, namesOf)
  return loose === undefined ? undefined : { row: loose, exact: false }
}

const looseRow = (key: string, rows: readonly VerifyRow[], scenarios: readonly string[], namesOf: (r: VerifyRow) => string[]): VerifyRow | undefined => {
  const contained = rows.filter(r =>
    namesOf(r).some(n => {
      const k = scenarioKey(n)
      return k.length >= 8 && (k.includes(key) || key.includes(k))
    }),
  )
  if (contained.length > 0) return contained[contained.length - 1]
  const mine = words(key)
  if (mine.size === 0) return undefined
  const others = scenarios.map(scenarioKey).filter(k => k !== key)
  const close = rows.filter(r => {
    if (namesOf(r).some(n => others.includes(scenarioKey(n)))) return false
    return namesOf(r).some(n => {
      const theirs = words(n)
      const shared = [...mine].filter(w => theirs.has(w)).length
      return shared >= 3 && shared / mine.size >= 0.6
    })
  })
  return close[close.length - 1]
}

/**
 * The verdict word — PASS, PARTIAL-PASS, FAIL, PARTIAL — of the newest round that has one, else null:
 * `### Verdict:` / `### Verdict (round 2):`, or the word opening the line under a bare `### Verdict`.
 * A round still running has no verdict yet; it must not wipe what the round before settled (the
 * criteria all went unchecked the moment verify opened round 4 of ISTL-7691). The rows it already
 * re-opened (`⏳`) or re-judged still win, row by row (`verifyRows`).
 */
export const lastVerdict = (verifyMd: string) => settledBy(verifyMd).word

const settledBy = (verifyMd: string): { word: string | null; round: number } => {
  const rounds = roundsOf(verifyMd)
  for (let i = rounds.length - 1; i >= 0; i--) {
    const word = /^### Verdict[^:\n]*(?::[ \t]*|[ \t]*\n)(PARTIAL-PASS|PASS|FAIL|PARTIAL)/m.exec(rounds[i] ?? '')?.[1]
    if (word !== undefined) return { word, round: i }
  }
  return { word: null, round: -1 }
}

// `likely`: verify's row says PASS but names the scenario only by its words (or not at all, under a
// PASS verdict) — between not judged and done: it is not counted as done until a row names it.
const RANK: Record<AcScenario['state'], number> = { fail: 5, partial: 4, open: 3, likely: 2, skipped: 1, pass: 0 }

/** Every criterion with its scenarios and the state they add up to. */
const DEFERRED = new Set<AcFate>(['later', 'post-release', 'not-fe'])

/**
 * The unit scenarios are proven by their specs, which verify never drives: green once an implement
 * round finished after the specs were last written (`/dev-implement` ends only on a green run).
 */
export const unitGreen = (stateMd: string) => {
  const lines = stateMd.split('\n')
  const lastOf = (re: RegExp) => lines.reduce((at, l, i) => (re.test(l) ? i : at), -1)
  const done = lastOf(/^implement done\b/)
  // a running implement round is changing the code under the specs: green again when it finishes
  return done !== -1 && done > lastOf(/^certify started\b/) && done > lastOf(/^implement started\b/)
}

export const criteria = (docs: { ticket: string; plan: string; scenarios: string; verify: string; state?: string }): { items: AcItem[]; source: 'ticket' | 'plan' | 'verify' | ''; extras: AcExtra[] } => {
  const fromTicket = ticketCriteria(docs.ticket)
  const list = fromTicket.length > 0 ? fromTicket : planCriteria(docs.plan)
  const map = specMap(docs.scenarios)
  // an `[extra]` check is outside the map: it never ticks a scenario, however close its words
  const rows = verifyRows(docs.verify).filter(r => !isExtraRow(r.name))
  const verdict = settledBy(docs.verify)
  // A round verify called PASS settles what it did not name row by row (unit rows not
  // re-driven, rows it spelled too differently to match) — but not a row a LATER round re-opened
  // (`⏳ … re-drive` in the round still running).
  const settles = (v: VerifyRow | undefined) => verdict.word === 'PASS' && (v === undefined || (v.round ?? 0) <= verdict.round)
  const isUnitGreen = unitGreen(docs.state ?? '')
  // A row verify named only by its criterion (`R7 (AC6) prod build`) is that criterion's one runtime scenario.
  const byCriterion = (row: MapRow) =>
    row.route === 'unit' ? undefined
    : row.acs
        .filter(n => map.filter(r => r.route !== 'unit' && r.acs.includes(n)).length === 1)
        .map(n => rows.filter(r => (r.acs ?? []).includes(n)).at(-1))
        .find(r => r !== undefined)
  // ✓ only from a row that names the scenario, green specs or the plan; a PASS found by its words, by its
  // criterion's number or by the round's verdict alone is `likely` (≈) — verify never said it of THIS scenario
  const judged = (row: MapRow): AcScenario => {
    const how = matchHow(row.name, rows, map.map(r => r.name))
    const v = how?.row ?? byCriterion(row)
    const seen = v?.state ?? 'open'
    const bySpecs = seen === 'open' && row.route === 'unit' && isUnitGreen
    const byVerdict = seen === 'open' && !bySpecs && settles(v)
    const isGuess = how === undefined || !how.exact
    const state = bySpecs ? 'pass' : byVerdict || (seen === 'pass' && isGuess) ? 'likely' : seen
    const basis = bySpecs ? 'specs' : byVerdict ? 'verdict' : v === undefined ? '' : how === undefined ? 'criterion' : how.exact ? 'row' : 'loose'
    return { name: row.name.slice(row.name.lastIndexOf(' · ') + 1).replace(/^·\s*/, ''), route: row.route, state, note: v?.note ?? '', reading: null, basis }
  }
  const extras: AcExtra[] = map
    .filter((row): row is MapRow & { origin: 'own' | 'user' } => row.origin !== 'ticket')
    .map(row => ({ ...judged(row), origin: row.origin, why: row.why }))
  if (list.length === 0) {
    // Neither the ticket nor the plan numbers its criteria: verify's own checklist is the list.
    return {
      source: rows.length > 0 ? 'verify' : '',
      items: rows.map((r, i) => {
        const state = r.state === 'open' && settles(r) ? 'likely' : r.state
        return { n: i + 1, text: r.name, state, note: state === 'pass' ? '' : r.note, scenarios: [], fate: '' as AcFate, fateNote: '' }
      }),
      extras,
    }
  }
  const source = fromTicket.length > 0 ? 'ticket' : 'plan'
  const fates = planFates(docs.plan)
  const items = list.map(({ n, text }): AcItem => {
    const { fate, note: fateNote } = fates.get(n) ?? { fate: '' as AcFate, note: '' }
    const scenarios: AcScenario[] = map
      .filter(row => row.origin === 'ticket' && row.acs.includes(n))
      .map(row => ({ ...judged(row), reading: row.readings.includes(n) ? row.why : null }))
    let state: AcState
    // What the plan leaves for later or for after the release is neither done nor a gap.
    if (DEFERRED.has(fate)) state = 'deferred'
    else if (scenarios.length === 0) state = fate === 'already' ? 'pass' : map.length === 0 || fate === 'every' ? 'open' : 'uncovered'
    else {
      const worst = scenarios.reduce((w, s) => (RANK[s.state] > RANK[w] ? s.state : w), 'pass' as AcScenario['state'])
      state = worst === 'skipped' && scenarios.some(s => s.state === 'pass') ? 'pass' : worst
    }
    const why = scenarios.find(s => s.state === state && s.note !== '' && (state === 'fail' || state === 'partial' || state === 'skipped'))
    return { n, text, state, note: why === undefined ? '' : `${why.name}: ${why.note}`, scenarios, fate, fateNote }
  })
  return { items, source, extras }
}

// `- [x] [extra] Prod dedup on the raw payload — PASS`: a check the gate asked for, outside the spec map.
const isExtraRow = (name: string) => /^\[extra\]/i.test(name.trim())

/**
 * Where plan.md, the spec map and verify.md disagree — each one a place where the pane would tick a
 * criterion by a guess, or leave one open that was done. Plan side: a criterion without a fate line,
 * a map row naming a criterion the ticket lacks, a criterion this round owes with no scenario. Verify
 * side, the newest finished round only: a runtime scenario it has no row for under its own title, a
 * row that names a scenario loosely (`R7 prod build`, several at once), a row that names none.
 */
export const acLint = (docs: { ticket: string; plan: string; scenarios: string; verify: string; state?: string }): AcFinding[] => {
  const out: AcFinding[] = []
  const fromTicket = ticketCriteria(docs.ticket)
  const list = fromTicket.length > 0 ? fromTicket : planCriteria(docs.plan)
  const map = specMap(docs.scenarios)
  const short = (name: string) => name.slice(name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').trim()
  if (/^### Scope\s*$/m.test(docs.plan) && list.length > 0) {
    const fates = planFates(docs.plan)
    const missing = list.filter(a => !fates.has(a.n)).map(a => `AC${a.n}`)
    if (missing.length > 0) out.push({ kind: 'no-fate', text: `plan.md § Scope не каже, що робимо з ${missing.join(', ')} — рядка «- AC<n> → <доля>» нема` })
    const known = new Set(list.map(a => a.n))
    for (const row of map) {
      const strange = row.acs.filter(n => !known.has(n))
      if (strange.length > 0) out.push({ kind: 'unknown-ac', text: `сценарій «${short(row.name)}» посилається на ${strange.map(n => `AC${n}`).join(', ')}, якого в тікеті нема` })
    }
    const c = criteria(docs)
    const owed = c.items.filter(a => a.state === 'uncovered' && (a.fate === 'round' || a.fate === '')).map(a => `AC${a.n}`)
    if (map.length > 0 && owed.length > 0) out.push({ kind: 'uncovered', text: `${owed.join(', ')}: план бере в цей раунд, але жоден сценарій spec map їх не перевіряє` })
  }
  const rounds = roundsOf(docs.verify)
  const last = rounds[rounds.length - 1] ?? ''
  // the last round once it has its checklist (ac-ledger.sh writes it at open, an ad-hoc agent first
  // thing): the agent lints before its verdict line, and the pane shows the names as they land
  const rows = docs.verify.trim() === '' ? [] : roundRows(last).filter(r => !isExtraRow(r.name))
  if (rows.length === 0) return out
  const keys = map.map(r => scenarioKey(r.name))
  const exact = new Set<string>()
  for (const row of rows) {
    const key = scenarioKey(row.name)
    if (keys.includes(key)) {
      exact.add(key)
      continue
    }
    const nearRows = map.filter(m => matchRow(m.name, [{ ...row, name: bareName(row.name) }], map.map(x => x.name)) !== undefined)
    // the scenario a loose row stands for is named once, by that row
    for (const m of nearRows) exact.add(scenarioKey(m.name))
    const near = nearRows.map(m => `«${short(m.name)}»`)
    out.push(
      near.length > 0
        ? { kind: 'loose', text: `рядок verify «${row.name}» — назвати дослівно як сценарій ${near.slice(0, 3).join(', ')}, по рядку на сценарій` }
        : { kind: 'orphan', text: `рядок verify «${row.name}» не називає жодного сценарію spec map — перейменувати або позначити [extra]` },
    )
  }
  for (const m of map) {
    if (m.route === 'unit' || exact.has(scenarioKey(m.name))) continue
    out.push({ kind: 'unjudged', text: `сценарій «${short(m.name)}» (${m.route}) без рядка в останньому раунді verify.md` })
  }
  return out
}
