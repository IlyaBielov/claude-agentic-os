import type { AcExtra, AcFate, AcFinding, AcItem, AcScenario, AcState } from './criteria-types'

// The ticket's acceptance criteria as a checklist: the list comes from the ticket
// (ticket.md § Acceptance criteria) or, for a ticket without one, from the plan
// (`- AC1 «…»`); each criterion's state from the scenarios that map to it
// (scenarios.md § Spec map) and how verify judged them (verify.md, last round).
// Where each scenario comes from is the spec map's AC cell: `AC3` the ticket's criterion as
// written · `AC3*` our reading of it · `own` added by us · `user` the person's decision; what
// the plan does with each criterion is its `- AC3 → <fate>: …` line in plan.md § Scope.
// The list is a tree in the ticket's order: each criterion, its one headline test (`★` in the
// Route cell), and under it the sub-criteria — every other scenario naming it, ours and the
// person's included (`AC8 · own — …`). A row naming no criterion stands apart, as a regression.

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
  const lines = ticketMd.slice(at).split('\n')
  // A description heading (#### Acceptance criteria) ends at the next heading of its level or higher, so its own
  // sub-headings (##### Variant A) stay inside and the next section (#### Open questions) is no criterion.
  const level = Math.max(3, /^(#+)/.exec(lines[0] ?? '')?.[1]?.length ?? 0)
  const rest = lines.slice(1)
  const end = rest.findIndex(l => new RegExp(`^#{1,${level}} `).test(l))
  const out: { n: number; text: string }[] = []
  // `1. …` / `1) …`, else top-level bullets `- …` / `* …` / `• …` numbered in order (Jira often lists them so —
  // without this the plan's own list became the only one, and a dropped criterion was invisible to every script)
  let bullets = 0
  for (const line of end === -1 ? rest : rest.slice(0, end)) {
    const m = /^\s*(\d+)[.)]\s+(.*)$/.exec(line)
    const b = m === null && bullets === out.length ? /^[-*•]\s+(.*)$/.exec(line.replace(/^ {0,1}/, '')) : null
    if (m !== null) out.push({ n: Number(m[1]), text: tidy(m[2] ?? '') })
    else if (b !== null) out.push({ n: ++bullets, text: tidy(b[1] ?? '') })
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

/** plan.md § Scope's lines, up to the next heading; [] without the section. One slicer for titles and fates. */
const scopeLines = (planMd: string): string[] => {
  const at = planMd.search(/^### Scope\s*$/m)
  if (at === -1) return []
  const lines = planMd.slice(at).split('\n').slice(1)
  const end = lines.findIndex(l => /^#{1,3} /.test(l))
  return end === -1 ? lines : lines.slice(0, end)
}

// § Scope's criterion lines: `- AC3 …`, `- AC8–AC10 …`, `- AC7, AC8 …` → the criteria named and the rest of the line.
const scopeEntries = (planMd: string): { ns: number[]; rest: string }[] => {
  const out: { ns: number[]; rest: string }[] = []
  for (const line of scopeLines(planMd)) {
    const m = /^\s*-\s*(AC\s*\d+(?:\s*[–—-]\s*(?:AC\s*)?\d+)?(?:\s*,\s*AC\s*\d+(?:\s*[–—-]\s*(?:AC\s*)?\d+)?)*)(.*)$/.exec(line)
    if (m === null) continue
    const ns: number[] = []
    for (const part of (m[1] ?? '').split(',')) {
      const [first, end] = [...part.matchAll(/\d+/g)].map(d => Number(d[0]))
      if (first === undefined) continue
      for (let n = first; n <= (end ?? first) && n - first < 50; n++) ns.push(n)
    }
    out.push({ ns, rest: m[2] ?? '' })
  }
  return out
}

/** plan.md § Scope: `- AC1 «short title» → …` (a range or a list shares its title) — the plan's short title per criterion. */
export const planTitles = (planMd: string): Map<number, string> => {
  const out = new Map<number, string>()
  for (const { ns, rest } of scopeEntries(planMd)) {
    // the «title» before the arrow, after a (gloss) or not
    const title = /^[^→«]*«([^»]+)»/.exec(rest.split('→')[0] ?? '')?.[1]
    if (title === undefined) continue
    for (const n of ns) if (!out.has(n)) out.set(n, tidy(title))
  }
  return out
}

export type MapRow = {
  name: string
  /** The criteria it proves as the ticket asks them; [] for ours and the person's rows. */
  acs: number[]
  /** Every criterion it names, whoever added it: the ones it stands under in the tree. */
  parents: number[]
  route: string
  /** `★` in the Route cell: the one acceptance test of the criterion the row stands under — the first it names. */
  headline: boolean
  /** The test it is, short: an e2e test id, a unit spec's file name, a check's command. */
  target: string
  /** The Target cell as written: `scripts/lib/ac-specs.ts` resolves a unit row's spec path from it. */
  targetCell: string
  /** The Files cell's globs (FE repo root): what the scenario depends on; [] without the column. */
  files: string[]
  /** `verify·e2e (test deferred — user, <gate>)`: an e2e row whose test the person put off — driven by hand meanwhile. */
  isTestDeferred: boolean
  /** A Route cell that says «deferred» in any other form (`e2e deferred`, `test deferred — later`): read as nothing. */
  isDeferralTypo: boolean
  /** `★ unit (no e2e: <why>)`: a headline only unit specs can prove, the reason stated — the person decides at the gate. */
  isUnitHead: boolean
  /** `★ verify·manual (accepted — user, <gate>)`: the person accepted a hand read as a shared-data criterion's
   *  proof (rules/flow-verify-design.md § Shared dev data) — a headline that needs a PASS row on this tree, no test. */
  isManualHead?: boolean
  /** ticket: answers to the criteria in `acs` · own: we added it · user: the person decided it */
  origin: 'ticket' | 'own' | 'user'
  /** The criteria it proves in our reading (`AC3*`), not as the ticket words them. */
  readings: number[]
  /** The cell's words after ` — `: what is ours in it, the risk, the gate. */
  why: string
  /** `AC3 · P2`: the plan budget's tier (rules/flow-verify-design.md § Budget) — P1 ★ / spec-negative / smoke-ring ·
   *  P2 a boundary, a state, depth · P3 the rest; '' when the row names none (a map from before the budget). */
  tier: '' | 'P1' | 'P2' | 'P3'
}

/** `PLAN_BUDGET=warn|block` (os-rebuild step 2): unset = the old behavior everywhere it is read. */
export const planBudget = (): '' | 'warn' | 'block' => {
  const v = (process.env.PLAN_BUDGET ?? '').trim().toLowerCase()
  return v === 'warn' || v === 'block' ? v : ''
}
/** Under the budget a `verify·manual` row that is not the criterion's ★ is EVIDENCE: shown, never a FAIL of the round. */
export const isEvidenceRow = (row: Pick<MapRow, 'route' | 'headline'>): boolean => planBudget() !== '' && row.route === 'manual' && !row.headline

// `AC1, AC3* — 6 pages, our pick` · `own — risk: logo.png is the push icon` · `user — plan gate`.
// A row naming no criterion and no origin (a map written before the tags) is ours.
export const acCell = (cell: string): Pick<MapRow, 'acs' | 'parents' | 'origin' | 'readings' | 'why' | 'tier'> => {
  const at = cell.search(/\s+—\s+/)
  const tagged = at === -1 ? cell : cell.slice(0, at)
  // `AC3 · P2` · `AC3 · own · P3`: the tier is a tag of its own, cut before the origin is read off the tail
  const tier = (/(?:^|[\s·,])(P[123])(?=$|[\s·,])/.exec(tagged)?.[1] ?? '') as MapRow['tier']
  const tags = tagged.replace(/(?:^|\s*[·,]?\s*)\bP[123]\b(?=$|[\s·,])/g, '').replace(/[\s·,]+$/, '')
  const why = at === -1 ? '' : cell.slice(at).replace(/^\s+—\s+/, '').trim()
  const refs = [...tags.matchAll(/AC\s*(\d+)(\*?)/gi)]
  const acs = refs.map(m => Number(m[1]))
  const readings = refs.filter(m => m[2] === '*').map(m => Number(m[1]))
  // `user` / `own` as a tag of their own (`AC3 · user`, a bare `own`), never inside a word like `user-facing`
  const origin = /(?:^|[\s·,])user\s*$/i.test(tags.trim()) ? 'user' : /(?:^|[\s·,])own\s*$/i.test(tags.trim()) || acs.length === 0 ? 'own' : 'ticket'
  return { acs: origin === 'ticket' ? acs : [], parents: [...new Set(acs)], origin, readings, why, tier }
}

// `new UI-ASSETS-SMOKE` / `UI-LEADFEED-FLOW-04` · `src/app/x/x.component.spec.ts (component, NEW)` → its file name ·
// a check's first `command`: what the test is, in a few words. A hand check is no test: '' (so is a
// cell that names none — `same spec` takes the row above's).
export const targetOf = (cell: string, route: string): string => {
  if (/^same\b/i.test(cell.trim())) return 'same'
  if (route === 'e2e') return /\b(?:new\s+)?UI-[A-Z0-9_]+(?:-[A-Z0-9_]+)*\b/.exec(cell)?.[0] ?? ''
  if (route === 'unit') return /([\w.-]+\.spec\.ts)\b/.exec(cell)?.[1] ?? ''
  if (route !== 'check') return ''
  const code = /`([^`]+)`/.exec(cell)?.[1]
  const text = (code ?? cell).replace(/\\\|/g, '|').replace(/\s+/g, ' ').trim()
  return text.length <= 40 ? text : `${text.slice(0, 39).trimEnd()}…`
}

// `★ verify·e2e` · `★ unit` · `check` → its route word and whether it is the criterion's headline test.
// The route is the cell's leading word (`check (not e2e: dist size)` is a check); a cell that opens with
// none of them — a map older than the words — falls back to what it mentions.
const routeOf = (cell: string): { route: string; headline: boolean } => {
  const headline = /^\s*★/.test(cell)
  const r = cell.replace(/^\s*★\s*/, '').trim().toLowerCase()
  const lead = /^(unit|check|e2e|manual|verify\s*·\s*e2e|verify\s*·\s*manual)(?![\w-])/.exec(r)?.[1]
  const route = lead !== undefined
    ? (lead === 'unit' ? 'unit' : lead === 'check' ? 'check' : lead.endsWith('e2e') ? 'e2e' : 'manual')
    : r.startsWith('unit') ? 'unit' : r.includes('e2e') ? 'e2e' : r.includes('manual') ? 'manual' : r.split(/\s/)[0] ?? ''
  return { route, headline }
}

// A `|` inside a backticked command (`grep -c x | wc -l`) splits the row: when it has more cells than the header,
// cells rejoin while one holds an odd count of backticks — and only if that gives the header's count, so a stray
// backtick in a name never swallows the row.
const cellsOf = (line: string, expected: number): string[] => {
  const raw = line.split(/(?<!\\)\|/)
  if (expected === 0 || raw.length <= expected) return raw.map(c => c.trim())
  const out: string[] = []
  for (const c of raw) {
    const last = out[out.length - 1]
    if (last !== undefined && ((last.match(/`/g) ?? []).length % 2 === 1)) out[out.length - 1] = `${last}|${c}`
    else out.push(c)
  }
  return (out.length === expected ? out : raw).map(c => c.trim())
}

/** scenarios.md § Spec map: `| Requirement · Scenario | AC1, AC3* | unit | …`. */
export const specMap = (scenariosMd: string): MapRow[] => {
  const at = scenariosMd.search(/^## Spec map/m)
  if (at === -1) return []
  const rows: MapRow[] = []
  const all = scenariosMd.slice(at).split('\n').slice(1)
  const stop = all.findIndex(l => /^#{1,2} /.test(l))
  const lines = stop === -1 ? all : all.slice(0, stop)
  const header = lines.find(l => /^\|\s*Requirement/i.test(l))
  const headCells = header === undefined ? [] : header.split(/(?<!\\)\|/).map(c => c.trim())
  const expected = headCells.length
  const filesCol = headCells.findIndex(c => /^files?$/i.test(c))
  const fromEnd = filesCol === -1 ? -1 : expected - filesCol
  for (const line of lines) {
    const cells = cellsOf(line, expected)
    if (cells.length < 4 || /^-+$/.test(cells[1] ?? '') || /^Requirement/i.test(cells[1] ?? '')) continue
    // `| … | — unchanged (living spec) | — |`: context the round does not drive, no row of its own.
    if (/^[—–-]*$/.test((cells[3] ?? '').trim())) continue
    const { route, headline } = routeOf(cells[3] ?? '')
    // a test carried on (`same spec`, `same test`) is the last earlier row's of the same route: the tree
    // order puts other routes between them
    const own = targetOf(cells[4] ?? '', route)
    const target = own === 'same' ? ([...rows].reverse().find(r => r.route === route)?.target ?? '') : own
    // only the person puts a test off: `(test deferred — user, <gate>)`; a deferral of ours is no deferral
    const isTestDeferred = route === 'e2e' && /\btest deferred\s*[—–-]\s*user\b/i.test(cells[3] ?? '')
    const isDeferralTypo = !isTestDeferred && /\bdeferred\b/i.test(cells[3] ?? '')
    // a criterion no browser can reach deterministically (the no-verdict rule): `★ unit (no e2e: <why>)`
    const isUnitHead = headline && route === 'unit' && /\(no e2e:\s*[^)]+\)/i.test(cells[3] ?? '')
    const isManualHead = headline && route === 'manual' && /\baccepted\s*[—–-]\s*user\b/i.test(cells[3] ?? '')
    const files = fromEnd === -1 || cells.length < expected ? []
      : (cells[cells.length - fromEnd] ?? '').replace(/`/g, ' ').split(/[,\s]+/).filter(g => g !== '' && !/^[—–-]+$/.test(g))
    rows.push({ name: cells[1] ?? '', ...acCell(cells[2] ?? ''), route, headline, target, targetCell: cells[4] ?? '', files, isTestDeferred, isDeferralTypo, isUnitHead, isManualHead })
  }
  return rows
}

// What a fate's leading word says, else what its words suggest (plans written before the words).
const FATE_WORD: Record<string, AcFate> = { 'this round': 'round', later: 'later', 'post-release': 'post-release', 'every commit': 'every', 'not fe': 'not-fe', 'already true': 'already', 'already done': 'already' }
// `strict` (a plan from 2026-10-18 on, written with the fate words): no leading word → `round` — guessing from the
// prose turned «implemented in step 2» into `later` and dropped a criterion of this round from the ship check
export const fateOf = (text: string, strict = false): { fate: AcFate; note: string } => {
  const plain = text.replace(/\*\*/g, '').trim()
  const word = /^(this round|later|post-release|every commit|not FE|already true|already done)\b\s*[:—–-]?\s*/i.exec(plain)
  if (word !== null) return { fate: FATE_WORD[(word[1] ?? '').toLowerCase()] ?? 'round', note: plain.slice(word[0].length).trim() }
  if (strict) return { fate: 'round', note: plain }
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
const afterGloss = (text: string): string => {
  // a «title» and a (gloss) may both stand before the arrow, in either order
  const once = stripGloss(text)
  return once === text.trimStart() ? once : stripGloss(once)
}
const stripGloss = (text: string) => {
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
export const planFates = (planMd: string, strict = false): Map<number, { fate: AcFate; note: string }> => {
  const out = new Map<number, { fate: AcFate; note: string }>()
  for (const entry of scopeEntries(planMd)) {
    const rest = afterGloss(entry.rest)
    if (!rest.startsWith('→')) continue
    for (const n of entry.ns) if (!out.has(n)) out.set(n, fateOf(rest.slice(1), strict))
  }
  return out
}

export type Media = { path: string; caption: string }

export type VerifyRow = {
  name: string
  state: AcScenario['state']
  note: string
  round?: number
  /** Every name the row went by: verify spells a carried row shorter each round. */
  aliases?: string[]
  /** `(AC6)` in a row's name: the criterion it says it proves. */
  acs?: number[]
  /** `shot:` / `clip:` sub-lines: screenshots and videos verify took, relative to work/<KEY>/. */
  shots?: Media[]
  clips?: Media[]
  /** `PASS (carried from round N …)` (ac-ledger's, `— by the caller` included): not driven this round, so its last media stand. */
  carried?: boolean
  /** `  route: <check|manual|e2e>` under the row: which of two map rows sharing a title it judges (ac-ledger writes it). */
  route?: string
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
      const key = id === undefined ? `${rowKey(name)}${row.route === undefined ? '' : `@${row.route}`}`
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
        // a carried row still shows the pictures of the round that drove it; a re-driven one only its own —
        // a FAILED re-check with no shot must not show the PASS picture of before
        shots: row.shots ?? (row.carried ? was?.shots : undefined),
        clips: row.clips ?? (row.carried ? was?.clips : undefined),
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
  // the row the sub-lines below belong to: the one last WRITTEN, which a numbered verdict puts back in its
  // ⏳ row's place, so it is not always the last in `out`
  let current: VerifyRow | undefined
  for (const line of round.split('\n')) {
    const h = /^(#{2,4}) (.*)$/.exec(line)
    if (h !== null) {
      current = undefined
      const isMatch = isRowsHead(h[2] ?? '')
      // a #### under a rows section stays in it
      if ((h[1] ?? '').length < 4) isSection = isMatch
      isRows = isMatch || ((h[1] ?? '').length === 4 && isSection)
      continue
    }
    if (!isRows) continue
    const routeSub = /^\s+route:\s*(\w+)\s*$/.exec(line)
    if (routeSub !== null && current !== undefined) { current.route = routeSub[1]; continue }
    // `  shot: screens/r1/row3-1.png — <caption>` · `  clip: …webm — <caption>` under a row: what verify saw, for the person
    const media = /^\s+(shot|clip):\s*(.+)$/.exec(line)
    if (media !== null && current !== undefined) {
      const field = media[1] === 'shot' ? 'shots' : 'clips'
      // `path — caption`, one file a line; the path has no spaces (`row<k>-<i>.png`), so a hyphen or an en dash
      // for the em dash still splits it
      const said = /^`?(\S+?)`?(?:\s+[—–-]\s+(.*))?$/.exec((media[2] ?? '').trim())
      if (said?.[1] !== undefined) current[field] = [...(current[field] ?? []), { path: said[1], caption: (said[2] ?? '').trim() }]
      continue
    }
    const m = /^- (?:\[([ xX])\]\s*)?((?:🟢|🔴|🟠|🟤|⏳|✅|❌|🟡)\s*)?(?:(\d+)\s+)?(.+?)(?:\s+—\s+(.*))?$/.exec(line)
    if (m === null) continue
    const rest = (m[5] ?? '').trim()
    const word = /^([A-Z]+)/.exec(rest)?.[1] ?? ''
    const mark = (m[2] ?? '').trim()
    const state: AcScenario['state'] =
      WORD[word] ?? (mark === '🔴' || mark === '❌' ? 'fail' : mark === '🟤' ? 'skipped' : mark === '🟠' ? 'partial'
        : m[1] === 'x' || m[1] === 'X' || mark === '🟢' || mark === '✅' ? 'pass' : 'open')
    const row: VerifyRow = { name: m[4] ?? '', state, note: rest.replace(/^[A-Z]+(?:\s*\([^)]*\))?\s*(?:with note)?\s*:?\s*/, '').trim() }
    if (/^[A-Z]+\s*\(carried\b/i.test(rest)) row.carried = true
    const n = m[3]
    const was = n === undefined ? undefined : at.get(n)
    current = row
    if (was !== undefined) out[was] = row
    else {
      if (n !== undefined) at.set(n, out.length)
      out.push(row)
    }
  }
  return out
}

// A row that names its Requirement (`Login · Shows an error`) is keyed by the whole name: two requirements may
// share a scenario title, and keying both by `shows an error` let a later PASS overwrite the other's FAIL.
const fullKey = (name: string) => name.replace(/^Scenario:\s*/i, '').replace(/\s*\([^)]*\)\s*$/, '').toLowerCase().replace(/\s+/g, ' ').trim()
const hasReq = (name: string) => name.includes(' · ')
const rowKey = (name: string) => (hasReq(name) ? `F:${fullKey(name)}` : scenarioKey(name))

// `Req · Scenario (manual)` → `scenario`: the part both files spell the same way.
const scenarioKey = (name: string) =>
  name.slice(name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').replace(/^Scenario:\s*/i, '').replace(/\s*\([^)]*\)\s*$/, '').toLowerCase().replace(/\s+/g, ' ').trim()

const STOP = new Set(['the', 'and', 'with', 'its', 'for', 'from', 'into', 'under', 'that', 'this', 'are', 'not', 'own'])
const words = (text: string) => new Set(text.toLowerCase().replace(/\([^)]*\)/g, ' ').split(/[^\p{L}\p{N}]+/u).filter(w => w.length >= 3 && !STOP.has(w)))

// Verify names its rows freely: the scenario verbatim, a shortened one, several in one row.
// Exact or contained first, else most of the scenario's words (3 at least); the latest row wins.
// A row that names another scenario of the map is that one's, never a near miss of this one.
export const matchRow = (scenario: string, rows: readonly VerifyRow[], scenarios: readonly string[] = [], route?: string): VerifyRow | undefined =>
  matchHow(scenario, rows, scenarios, route)?.row

/** matchRow, and whether verify named the scenario itself (`exact`) or the row was found by its words. */
export const matchHow = (scenario: string, rows: readonly VerifyRow[], scenarios: readonly string[] = [], route?: string): { row: VerifyRow; exact: boolean } | undefined => {
  const key = scenarioKey(scenario)
  const full = fullKey(scenario)
  const namesOf = (r: VerifyRow) => [r.name, ...(r.aliases ?? [])]
  // a row naming the same Requirement + scenario always matches; by the scenario title alone only while no other
  // map row shares that title
  const ambiguous = scenarios.some(s => scenarioKey(s) === key && fullKey(s) !== full)
  // (the Requirement part may be spelled differently in the two files — then the unambiguous scenario decides)
  const same = (n: string) => n === scenario || (hasReq(n) && hasReq(scenario) && fullKey(n) === full) || (scenarioKey(n) === key && !ambiguous)
  // two map rows sharing a title (a check and its hand twin): a row tagged with the other route is never this one's
  const exact = rows.filter(r => namesOf(r).some(same) && (route === undefined || r.route === undefined || r.route === route))
    .sort((a, b) => (a.round ?? 0) - (b.round ?? 0) || Number(a.route === route) - Number(b.route === route))
  const exactRow = exact[exact.length - 1]
  if (exactRow !== undefined) return { row: exactRow, exact: true }
  const loose = looseRow(key, rows, scenarios, namesOf)
  return loose === undefined ? undefined : { row: loose, exact: false }
}

const looseRow = (key: string, rows: readonly VerifyRow[], scenarios: readonly string[], namesOf: (r: VerifyRow) => string[]): VerifyRow | undefined => {
  const others = scenarios.map(scenarioKey).filter(k => k !== key)
  // a row naming another scenario of the map is that one's, even when its title contains this one's
  const contained = rows.filter(r =>
    !namesOf(r).some(n => others.includes(scenarioKey(n))) &&
    namesOf(r).some(n => {
      const k = scenarioKey(n)
      return k.length >= 8 && (k.includes(key) || key.includes(k))
    }),
  )
  if (contained.length > 0) return contained[contained.length - 1]
  const mine = words(key)
  if (mine.size === 0) return undefined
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

/**
 * work/<KEY>/ac-runs.md — written by fe-check.sh `ac <n>` (one criterion's unit specs on the warm runner)
 * and `suite` (every criterion at once): `AC2 unit: PASS <ISO> · tree <sha> · 3 spec file(s) · a.spec.ts,
 * b.spec.ts[ · <note>]`. The last line per key wins; `own` is the unit rows under no criterion.
 */
export type AcRun = { state: 'pass' | 'fail'; iso: string; tree: string; files: string[]; note: string }
export const acRuns = (md: string): Map<string, AcRun> => {
  const out = new Map<string, AcRun>()
  for (const line of md.split('\n')) {
    const m = /^(AC\d+|own) unit: (PASS|FAIL) (\S+) · tree (\S+) · \d+ spec file\(s\) · ([^·]*)(?: · (.*))?$/.exec(line.trim())
    if (m === null) continue
    out.set(m[1] as string, { state: m[2] === 'PASS' ? 'pass' : 'fail', iso: m[3] ?? '', tree: m[4] ?? '', files: (m[5] ?? '').split(/,\s*/).map(f => f.trim()).filter(Boolean), note: (m[6] ?? '').trim() })
  }
  return out
}
// a Files glob (`src/app/pages/x/**`, `src/assets/img/sphere.*`, a bare folder) → the paths it covers
export const globRe = (glob: string): RegExp => {
  const g = glob.replace(/^\.\//, '').replace(/\/+$/, '')
  if (g === '*' || g === '**' || /^any$/i.test(g)) return /.*/
  const body = g.replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*\*\/?/g, '\0').replace(/\*/g, '[^/]*').replace(/\?/g, '[^/]').replace(/\0/g, '.*')
  return /[*?]/.test(g) ? new RegExp(`^${body}$`) : new RegExp(`^${body}(?:/.*)?$`)
}

/** `every commit` (lint · tests green) holds once /dev-push shipped the current code — it pushes only
 *  after lint-parity and a green full suite; an implement round after the ship re-opens it. */
export const shippedGreen = (stateMd: string) => {
  const lines = stateMd.split('\n')
  const lastOf = (re: RegExp) => lines.reduce((at, l, i) => (re.test(l) ? i : at), -1)
  const ship = lastOf(/^ship done\b/)
  return ship !== -1 && ship > lastOf(/^implement started\b/)
}

/** …or once check.md's last round (fe-check gate: tsc · lint · the full suite · the build) is PASS on the tree as it
 *  stands — the proof exists before any push. No tree known (an archived round) → the round must be newer than
 *  the last `implement started`. */
export const checkedGreen = (checkMd: string, stateMd: string, treeNow?: string | null) => {
  const last = [...checkMd.matchAll(/^## round \d+ · (\S+) · tree ([0-9a-f]+) · (\S+)/gm)].at(-1)
  if (last === undefined || last[3] !== 'PASS') return false
  if (treeNow) return last[2] === treeNow
  const started = [...stateMd.matchAll(/^implement started: (\S+)/gm)].at(-1)?.[1]
  return started === undefined || Date.parse(last[1]) >= Date.parse(started)
}

type Parsed = { list: { n: number; text: string }[]; map: MapRow[]; fates: Map<number, { fate: AcFate; note: string }> }
export type AcDocs = {
  ticket: string; plan: string; scenarios: string; verify: string; state?: string
  /** work/<KEY>/ac-runs.md — per-criterion unit runs; without it (or a criterion it lacks) unit rows fall back to `unitGreen`. */
  acRuns?: string
  /** The runtime files changed since a recorded tree (ac-status.ts, with git); null = unknown. The pane passes none: it ticks the last run. */
  moved?: (tree: string) => readonly string[] | null
  /** work/<KEY>/check.md and the worktree's tree id now — `every commit` is proven by a PASS round on this tree. */
  check?: string; tree?: string | null
}
export const criteria = (docs: AcDocs): { items: AcItem[]; source: 'ticket' | 'plan' | 'verify' | ''; extras: AcExtra[]; parsed: Parsed } => {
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
  const runs = acRuns(docs.acRuns ?? '')
  // the run that judged a unit row: the newest among the criteria it stands under; `own` for a row under none
  const runOf = (row: MapRow): AcRun | undefined => {
    const keys = row.parents.length > 0 ? row.parents.map(n => `AC${n}`) : ['own']
    return keys.map(k => runs.get(k)).filter((r): r is AcRun => r !== undefined).sort((a, b) => (a.iso < b.iso ? 1 : -1))[0]
  }
  // a PASS whose tree is behind the worktree on a file the row depends on is owed a run again
  const staleOn = (row: MapRow, run: AcRun): string | null => {
    const changed = docs.moved?.(run.tree)
    if (changed === null || changed === undefined || row.files.length === 0) return null
    const res = row.files.map(globRe)
    return changed.find(f => res.some(re => re.test(f))) ?? null
  }
  const isShippedGreen = shippedGreen(docs.state ?? '') || checkedGreen(docs.check ?? '', docs.state ?? '', docs.tree)
  // A row verify named only by its criterion (`R7 (AC6) prod build`) is that criterion's one runtime scenario.
  const byCriterion = (row: MapRow) =>
    row.route === 'unit' ? undefined
    : row.acs
        .filter(n => map.filter(r => r.route !== 'unit' && r.acs.includes(n)).length === 1)
        .map(n => rows.filter(r => (r.acs ?? []).includes(n)).at(-1))
        .find(r => r !== undefined)
  // ✓ only from a row that names the scenario, green specs or the plan; a PASS found by its words, by its
  // criterion's number or by the round's verdict alone is `likely` (≈) — verify never said it of THIS scenario
  const judge = (row: MapRow, stands: Stands): AcScenario => {
    const how = matchHow(row.name, rows, map.map(r => r.name), row.route)
    const v = how?.row ?? byCriterion(row)
    const seen = v?.state ?? 'open'
    // a unit row: its criterion's recorded run (fe-check.sh ac / suite) first, else green once implement ended
    const run = seen === 'open' && row.route === 'unit' ? runOf(row) : undefined
    const stale = run?.state === 'pass' ? staleOn(row, run) : null
    const runNote = run === undefined ? '' : run.state === 'fail' ? (run.note || 'червоний спек на прогоні AC') : stale === null ? '' : `файл змінився після прогону: ${stale}`
    const bySpecs = seen === 'open' && row.route === 'unit' && (run === undefined ? isUnitGreen : run.state === 'pass' && stale === null)
    const byVerdict = seen === 'open' && !bySpecs && run === undefined && settles(v)
    const isGuess = how === undefined || !how.exact
    const state = bySpecs ? 'pass' : run?.state === 'fail' ? 'fail' : byVerdict || (seen === 'pass' && isGuess) ? 'likely' : seen
    const basis = bySpecs || run?.state === 'fail' ? 'specs' : byVerdict ? 'verdict' : v === undefined ? '' : how === undefined ? 'criterion' : how.exact ? 'row' : 'loose'
    return {
      name: row.name.slice(row.name.lastIndexOf(' · ') + 1).replace(/^·\s*/, ''),
      route: row.route, state, note: v?.note ?? runNote, reading: null, basis,
      // pictures belong to the rows verify drives in the app, never to a unit row that shares the row's name
      ...(v?.shots === undefined || row.route === 'unit' ? {} : { shots: v.shots }),
      ...(v?.clips === undefined || row.route === 'unit' ? {} : { clips: v.clips }),
      origin: row.origin, why: row.origin === 'ticket' ? '' : row.why, headline: row.headline, target: row.target, parents: row.parents, key: row.name,
      isTestDeferred: row.isTestDeferred,
      home: homeOf(row, stands),
      ...(isEvidenceRow(row) ? { evidence: true } : {}),
    }
  }
  const fates = planFates(docs.plan, ([...(docs.state ?? '').matchAll(/^plan done: (\S+)/gm)].pop()?.[1] ?? '') >= '2026-10-18')
  // the criteria a row can stand under: the ticket's, and not one the plan leaves (its children are not drawn)
  const stands = standsOf(list, fates)
  const live = stands.live
  // every row judged once, here — after the sets its home needs
  const judgedByRow = new Map(map.map(row => [row, judge(row, stands)] as const))
  const judged = (row: MapRow): AcScenario => judgedByRow.get(row) as AcScenario
  // ours and the person's rows stand under the criteria they name; a row naming none of the live ones stands
  // apart, so a guard under a deferred criterion is still in sight (and its failure still counted)
  const extras: AcExtra[] = map
    .filter((row): row is MapRow & { origin: 'own' | 'user' } => row.origin !== 'ticket' && (list.length === 0 || !row.parents.some(n => live.has(n))))
    .map(row => ({ ...judged(row), headline: false, origin: row.origin, why: row.why }))
  if (list.length === 0) {
    // Neither the ticket nor the plan numbers its criteria: verify's own checklist is the list.
    return {
      source: rows.length > 0 ? 'verify' : '',
      items: rows.map((r, i) => {
        const state = r.state === 'open' && settles(r) ? 'likely' : r.state
        return { n: i + 1, text: r.name, title: '', state, note: state === 'pass' ? '' : r.note, scenarios: [], children: [], fate: '' as AcFate, fateNote: '' }
      }),
      extras,
      parsed: { list, map, fates },
    }
  }
  const source = fromTicket.length > 0 ? 'ticket' : 'plan'
  const titles = source === 'ticket' ? planTitles(docs.plan) : new Map<number, string>()
  const items = list.map(({ n, text }): AcItem => {
    const { fate, note: fateNote } = fates.get(n) ?? { fate: '' as AcFate, note: '' }
    const scenarios: AcScenario[] = map
      .filter(row => row.origin === 'ticket' && row.acs.includes(n))
      .map(row => ({ ...judged(row), headline: isHeadOf(row, n, stands) && isValidHead(row), reading: row.readings.includes(n) ? row.why : null }))
    // ours and the person's sub-criteria: they can hold a criterion back, never tick one alone
    const children: AcScenario[] = map
      .filter(row => row.origin !== 'ticket' && row.parents.includes(n))
      .map(row => ({ ...judged(row), headline: false, reading: row.readings.includes(n) ? row.why : null }))
    // EVIDENCE (a hand read under PLAN_BUDGET) is shown beside the criterion and never moves its state
    // (a criterion proven by nothing else keeps them: no ★ is acLint's finding, never a silent pass)
    const counted = (l: readonly AcScenario[]) => (l.some(s => s.evidence !== true) ? l.filter(s => s.evidence !== true) : l)
    const worstOf = (l: readonly AcScenario[]) => counted(l).reduce((w, s) => (RANK[s.state] > RANK[w] ? s.state : w), 'pass' as AcScenario['state'])
    // ours and the person's hold a criterion back — failed, partly, not judged — but a skipped one never does
    const held = worstOf(children.filter(s => s.state !== 'skipped'))
    let state: AcState
    // What the plan leaves for later or for after the release is neither done nor a gap.
    if (DEFERRED.has(fate)) state = 'deferred'
    else if (scenarios.length === 0) {
      const base: AcState = fate === 'already' || (fate === 'every' && isShippedGreen) ? 'pass' : map.length === 0 || fate === 'every' ? 'open' : 'uncovered'
      // already true is held back by any of ours not done; a gap stays a gap — no ticket row proves it,
      // whatever ours say (a failed one of ours shows under it, the pane counts it)
      state = base === 'pass' ? held : base === 'uncovered' ? 'uncovered' : held === 'fail' || held === 'partial' ? held : base
    } else {
      // skipped rows count as done only beside a passing row that stands here (not one shared from another
      // criterion), and never when the criterion's own headline test is the one skipped
      const own = worstOf(scenarios)
      const homed = scenarios.filter(s => (s.home ?? n) === n)
      const isHeadSkipped = scenarios.some(s => s.headline === true && s.state === 'skipped')
      const ticketState: AcState = own === 'skipped' && !isHeadSkipped && homed.some(s => s.state === 'pass') ? 'pass' : own
      // ours hold a done criterion back by anything not done; a skipped one only by a failure; the rest by what is worse
      state = ticketState === 'pass' ? held
        : ticketState === 'skipped' ? (held === 'fail' || held === 'partial' ? held : 'skipped')
        : RANK[held] > RANK[ticketState as AcScenario['state']] && held !== 'pass' ? held : ticketState
    }
    const why = [...scenarios, ...children].find(s => s.state === state && s.note !== '' && (state === 'fail' || state === 'partial' || state === 'skipped'))
    // the criterion's recorded unit run, read off its judged unit rows: red → fail · a row owed a run again → stale · else pass
    const run = runs.get(`AC${n}`)
    const units = [...scenarios, ...children].filter(s => s.route === 'unit')
    const unitRun = run === undefined || units.length === 0 ? null
      : { state: run.state === 'fail' || units.some(s => s.state === 'fail' && s.basis === 'specs') ? 'fail' as const : units.some(s => s.state === 'open' && s.note !== '') ? 'stale' as const : 'pass' as const, iso: run.iso }
    return { n, text, title: titles.get(n) ?? '', state, note: why === undefined ? '' : `${why.name}: ${why.note}`, scenarios, children, fate, fateNote, unitRun }
  })
  return { items, source, extras, parsed: { list, map, fates } }
}

/** A proof's mark, the same on the pane and at the gate: ★ the headline · + ours · ◆ the person's · ✎ our reading · '' the rest. */
export const signOf = (s: Pick<AcScenario, 'headline' | 'origin' | 'reading'>): '★' | '+' | '◆' | '✎' | '' =>
  s.headline === true ? '★' : s.origin === 'own' ? '+' : s.origin === 'user' ? '◆' : s.reading !== null && s.reading !== undefined ? '✎' : ''

// The criteria a row can stand under in the tree: the ticket's, and not one the plan leaves.
// `live`: not deferred, its children are drawn · `round`: this round proves it (an already-true or every-commit
// criterion is live but carries no ★)
type Stands = { live: ReadonlySet<number>; round: ReadonlySet<number> }
const standsOf = (list: readonly { n: number }[], fates: Map<number, { fate: AcFate }>): Stands => {
  const fate = (n: number) => fates.get(n)?.fate ?? ''
  return {
    live: new Set(list.map(a => a.n).filter(n => !DEFERRED.has(fate(n)))),
    round: new Set(list.map(a => a.n).filter(n => fate(n) === 'round' || fate(n) === '')),
  }
}
// Where a row stands in full: the first live criterion it names (a deferred one draws nothing); under the others it is shared.
const homeOf = (row: MapRow, st: Stands) => row.parents.find(n => st.round.has(n)) ?? row.parents.find(n => st.live.has(n)) ?? row.parents[0]
// A ★ row naming two criteria (`AC7/AC1`) heads the one it stands under, its home; under the other it is a sub-criterion.
const isHeadOf = (row: MapRow, n: number, st: Stands) => row.headline && homeOf(row, st) === n && st.round.has(n)
// The lint's headline: the ticket's own row (only it can tick the criterion) and a test, e2e or a check.
const isValidHead = (row: MapRow) => row.origin === 'ticket' && (row.route === 'e2e' || row.route === 'check' || row.isUnitHead || row.isManualHead === true)

// `- [x] [extra] Prod dedup on the raw payload — PASS`: a check the gate asked for, outside the spec map.
const isExtraRow = (name: string) => /^\[extra\]/i.test(name.trim())

/**
 * Where plan.md, the spec map and verify.md disagree — each one a place where the pane would tick a
 * criterion by a guess, or leave one open that was done. Plan side: a criterion without a fate line,
 * a map row naming a criterion the ticket lacks, a criterion this round owes with no scenario. Verify
 * side, the newest finished round only: a runtime scenario it has no row for under its own title, a
 * row that names a scenario loosely (`R7 prod build`, several at once), a row that names none.
 */
export const acLint = (docs: AcDocs, computed?: ReturnType<typeof criteria>): AcFinding[] => {
  const out: AcFinding[] = []
  // one parse, the same one criteria() made: the list, the map and the fates can never differ from the pane's
  const c = computed ?? criteria(docs)
  const { list, map, fates } = c.parsed
  const short = (name: string) => name.slice(name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').trim()
  if (/^### Scope\s*$/m.test(docs.plan) && list.length > 0) {
    const missing = list.filter(a => !fates.has(a.n)).map(a => `AC${a.n}`)
    if (missing.length > 0) out.push({ kind: 'no-fate', text: `plan.md § Scope не каже, що робимо з ${missing.join(', ')} — рядка «- AC<n> → <доля>» нема` })
    const known = new Set(list.map(a => a.n))
    for (const row of map) {
      const strange = row.parents.filter(n => !known.has(n))
      if (strange.length > 0) out.push({ kind: 'unknown-ac', text: `сценарій «${short(row.name)}» посилається на ${strange.map(n => `AC${n}`).join(', ')}, якого в тікеті нема` })
    }
    const owed = c.items.filter(a => a.state === 'uncovered' && (a.fate === 'round' || a.fate === '')).map(a => `AC${a.n}`)
    if (map.length > 0 && owed.length > 0) out.push({ kind: 'uncovered', text: `${owed.join(', ')}: план бере в цей раунд, але жоден сценарій spec map їх не перевіряє` })
  }
  // The tree, once the map marks headline tests (`★`; a map written before them is not held to it):
  // one headline per criterion this round proves, a test under every sub-criterion of ours or the person's.
  if (list.length > 0 && map.some(r => r.headline)) {
    const stands = standsOf(list, fates)
    for (const r of map.filter(x => x.headline && (!isValidHead(x) || !stands.round.has(homeOf(x, stands) ?? -1)))) {
      // the first thing wrong, in the order a planner fixes it: who wrote the row, its route, where it stands
      const why = r.origin !== 'ticket'
        ? `це рядок ${r.origin === 'own' ? 'наш (own)' : 'твого рішення (user)'}, а головний тест — рядок самого тікета`
        : r.route === 'manual'
        ? 'маршрут verify·manual, а головний тест — e2e або check; e2e відкладено твоїм рішенням → `★ verify·e2e (test deferred — user, <гейт>)`; ручну перевірку спільних даних ти прийняв → `★ verify·manual (accepted — user, <гейт>)`'
        : r.route === 'unit' && !isValidHead(r)
        ? 'unit-головний тест лише з причиною: `★ unit (no e2e: <чому браузер цього не доведе>)` — і це питання до тебе на гейті'
        : !isValidHead(r)
        ? `маршрут ${r.route}, а головний тест — e2e або check`
        : 'він стоїть під критерієм, який цей раунд не доводить (вже так, кожен коміт, відкладено) — там ★ не ставлять'
      out.push({ kind: 'bad-headline', text: `★ на «${short(r.name)}» не рахується: ${why}` })
    }
    for (const a of list) {
      const fate = fates.get(a.n)?.fate ?? ''
      if (fate !== 'round' && fate !== '') continue
      const heads = map.filter(r => isHeadOf(r, a.n, stands) && isValidHead(r))
      const hasRows = map.some(r => r.origin === 'ticket' && r.acs.includes(a.n))
      // a ★ that does not count is already named (bad-headline): the same gap is not named twice
      const hasStar = map.some(r => r.headline && homeOf(r, stands) === a.n)
      if (heads.length === 0 && hasRows && !hasStar) out.push({ kind: 'no-headline', text: `AC${a.n} без головного тесту — позначити ★ один сценарій: e2e; check, якщо браузер цього не бачить; \`★ unit (no e2e: …)\`, якщо браузер не дійде детерміновано` })
      else if (heads.length > 1) out.push({ kind: 'two-headlines', text: `AC${a.n}: ★ у ${heads.length} сценаріях (${heads.map(r => `«${short(r.name)}»`).join(', ')}) — головний тест один, решта під-AC` })
    }
    for (const r of map) {
      if (r.isDeferralTypo) out.push({ kind: 'bad-deferral', text: `«${short(r.name)}»: відкладений тест пишеться \`verify·e2e (test deferred — user, <гейт>)\` — інша форма не рахується ні тестом, ні відкладенням` })
      if (r.origin === 'user' && r.parents.length === 0) out.push({ kind: 'no-ac', text: `твоє рішення «${short(r.name)}» не стоїть під жодним AC — дописати AC<n> у клітинку AC` })
      const isTest = r.route === 'unit' || r.route === 'e2e' || r.route === 'check'
      // ours must be tests; a decision of the person's may be proven by a judgment (a look, a read-back)
      if (r.origin === 'own' && r.parents.some(n => stands.live.has(n)) && !isTest) {
        out.push({ kind: 'no-test', text: `під-AC «${short(r.name)}» без тесту (${r.route === 'manual' ? 'verify·manual' : r.route}) — unit, e2e або check` })
      }
    }
  }
  const rounds = roundsOf(docs.verify)
  const last = rounds[rounds.length - 1] ?? ''
  // the last round once it has its checklist (ac-ledger.sh writes it at open, an ad-hoc agent first
  // thing): the agent lints before its verdict line, and the pane shows the names as they land
  const rows = docs.verify.trim() === '' ? [] : roundRows(last).filter(r => !isExtraRow(r.name))
  if (rows.length === 0) return out
  // The last verify round is stale when a plan or an implement round started after it: the contract may have
  // moved (a scenario added or renamed by a gate answer), and the next verify round owes those rows. Its
  // verify-side findings are then pending, not disagreements; a verify round begun since makes them real again.
  const stateLines = (docs.state ?? '').split('\n')
  const lastAt = (re: RegExp) => stateLines.reduce((a, l, i) => (re.test(l) ? i : a), -1)
  // the six-step flow verifies inside Review (`review started/done`); `verify …` lines are the older flow's
  const verifyAt = lastAt(/^(verify|review) (started|done)\b/)
  const isVerifyAfterPlan = docs.state === undefined || verifyAt > lastAt(/^plan done\b/)
  // A FAIL verdict the person already answered sends the ticket back to Implement: the next verify round owes
  // the rows, including those of scenarios the gate's answer added (ISTL-7710 — 4 «розбіжності» that were the fix round's own).
  const verifyDoneAt = lastAt(/^(verify|review) done\b/)
  // answered = the person approved the FAIL (older flow) or a fix round started after it (Виправити approves nothing)
  const isFailAnswered = verifyDoneAt >= 0 && /^(verify|review) done \(FAIL\b/.test(stateLines[verifyDoneAt] ?? '') &&
    (lastAt(/^verify gate: approved\b/) > verifyDoneAt || lastAt(/^implement started\b/) > verifyDoneAt) &&
    verifyAt < lastAt(/^implement started\b/)   // a review / verify round begun since makes its findings real again
  const isVerifyStale = docs.state !== undefined && (isFailAnswered || verifyAt < Math.max(lastAt(/^plan done\b/), lastAt(/^implement started\b/)))
  const pending = isVerifyStale ? { pending: true as const } : {}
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
        ? { kind: 'loose', text: `рядок verify «${row.name}» — назвати дослівно як сценарій ${near.slice(0, 3).join(', ')}, по рядку на сценарій`, ...pending }
        : { kind: 'orphan', text: `рядок verify «${row.name}» не називає жодного сценарію spec map — перейменувати або позначити [extra]` },
    )
  }
  // a scenario the plan added after the newest verify round cannot have a row yet; only a verify round
  // begun after the latest plan leaves one unjudged — and one an implement round reopened is pending
  for (const m of map) {
    if (m.route === 'unit' || exact.has(scenarioKey(m.name)) || !isVerifyAfterPlan) continue
    out.push({ kind: 'unjudged', text: `сценарій «${short(m.name)}» (${m.route}) без рядка в останньому раунді verify.md`, scenario: short(m.name), route: m.route, ...pending })
  }
  return out
}

/**
 * The plan budget (os-rebuild step 2, rules/flow-verify-design.md § Budget) — what `scenarios-lint.sh` prints under
 * `PLAN_BUDGET=warn` and turns into NEEDS-DECISION under `block`. Pure: the two files in, the violations out.
 * - ceiling: the set (`#### Scenario:` blocks) against the surfaces of `### Scope` — 1 → 25 · 2 → 40 · 3+ → 60;
 *   a `BUDGET-OVERRIDE: <risk>` line under `### Decisions` lifts it (named, not counted)
 * - per criterion: the ★ plus at most two rows under it (`over`: the rows past ★+2, summed)
 * - `AC · own`: at most one per criterion and only `unit` (`own`: their count against the criteria)
 * - one spec file per criterion: two criteria's unit rows never share a Target file (a shared one goes to Foundation)
 */
export type BudgetReport = {
  scenarios: number; rows: number; surfaces: number; surfacesFrom: 'scope' | 'guess'; ceiling: number; override: string
  over: number; overByAc: { n: number; rows: number }[]
  own: number; ownAllowed: number; ownTwice: number[]; ownNotUnit: number
  sharedSpecs: { file: string; acs: number[] }[]; untiered: number
  violations: string[]
}
const SURFACE_KINDS: [string, RegExp][] = [
  ['component', /\.component\.(?:ts|html|scss|\{)/],
  ['store', /\.store\.ts|\.feature\.ts|\/store\//],
  ['endpoint', /(?:^|\/)(?:api|endpoints?|http)[/.-]|[.-]api\.|\.resource\./],
]
export const planBudgetReport = (scenariosMd: string, planMd: string): BudgetReport => {
  const map = specMap(scenariosMd)
  const scenarios = (scenariosMd.match(/^#### Scenario: /gm) ?? []).length
  const scope = /^### Scope\s*\n([\s\S]*?)(?=^###? |(?![\s\S]))/m.exec(planMd)?.[1] ?? ''
  const declared = /^\s*-\s*(?:Surfaces|Поверхні)\s*:\s*(\d+)/im.exec(scope)?.[1]
  const modify = /Files to modify[\s\S]*?(?=^\s*-\s*Files to read|^\s*-\s*Acceptance criteria|(?![\s\S]))/m.exec(scope)?.[0] ?? ''
  const paths = [...modify.matchAll(/`([^`]+)`/g)].map(m => m[1] ?? '')
  const guessed = SURFACE_KINDS.filter(([, re]) => paths.some(p => re.test(p))).length
  const surfaces = declared !== undefined ? Number(declared) : Math.max(1, guessed)
  const ceiling = surfaces <= 1 ? 25 : surfaces === 2 ? 40 : 60
  const decisions = /^### Decisions\s*\n([\s\S]*?)(?=^###? |(?![\s\S]))/m.exec(planMd)?.[1] ?? ''
  const override = /BUDGET-OVERRIDE:\s*(.+)/.exec(decisions)?.[1]?.trim() ?? ''
  // a row stands under its first criterion (the tree's home); rows under none are «Поза AC» and outside the per-AC cap
  const byAc = new Map<number, MapRow[]>()
  for (const r of map) { const n = r.parents[0]; if (n !== undefined) byAc.set(n, [...(byAc.get(n) ?? []), r]) }
  const overByAc = [...byAc].filter(([, l]) => l.length > 3).map(([n, l]) => ({ n, rows: l.length })).sort((a, b) => a.n - b.n)
  const over = overByAc.reduce((s, a) => s + a.rows - 3, 0)
  const ownRows = map.filter(r => r.origin === 'own' && r.parents.length > 0)
  const listed = [...new Set(planCriteria(planMd).map(a => a.n))]
  const ownAllowed = listed.length > 0 ? listed.length : byAc.size
  const ownTwice = [...new Set(ownRows.map(r => r.parents[0] as number))].filter(n => ownRows.filter(r => r.parents[0] === n).length > 1).sort((a, b) => a - b)
  const ownNotUnit = ownRows.filter(r => r.route !== 'unit').length
  const specAcs = new Map<string, Set<number>>()
  for (const r of map) {
    const n = r.parents[0]
    if (r.route !== 'unit' || n === undefined || r.target === '') continue
    specAcs.set(r.target, new Set([...(specAcs.get(r.target) ?? []), n]))
  }
  const sharedSpecs = [...specAcs].filter(([, s]) => s.size > 1).map(([file, s]) => ({ file, acs: [...s].sort((a, b) => a - b) }))
  const untiered = map.filter(r => r.tier === '').length
  const violations: string[] = []
  if (scenarios > ceiling) violations.push(`${scenarios} рядків проти стелі ${ceiling} (${surfaces} поверхн${surfaces === 1 ? 'я' : 'і'}${declared === undefined ? ' за Files to modify' : ''})${override === '' ? '' : ` — BUDGET-OVERRIDE: ${override}`}`)
  if (over > 0) violations.push(`${over} понад ★+2 (${overByAc.map(a => `AC${a.n}: ${a.rows}`).join(', ')})`)
  if (ownRows.length > ownAllowed || ownTwice.length > 0) violations.push(`own ${ownRows.length} > ${ownAllowed}${ownTwice.length > 0 ? ` (більше одного під ${ownTwice.map(n => `AC${n}`).join(', ')})` : ''}`)
  if (ownNotUnit > 0) violations.push(`own не unit: ${ownNotUnit} рядк${ownNotUnit === 1 ? '' : 'и'} — \`AC · own\` лише unit`)
  for (const s of sharedSpecs) violations.push(`один spec-файл на ${s.acs.length} AC: ${s.file} (${s.acs.map(n => `AC${n}`).join(', ')}) — спільне у Foundation з власним spec`)
  // an override names the risk that lifts the ceiling — that line alone is not a violation
  const counted = override === '' ? violations : violations.filter(v => !v.includes('BUDGET-OVERRIDE'))
  return { scenarios, rows: map.length, surfaces, surfacesFrom: declared === undefined ? 'guess' : 'scope', ceiling, override, over, overByAc, own: ownRows.length, ownAllowed, ownTwice, ownNotUnit, sharedSpecs, untiered, violations: counted }
}
