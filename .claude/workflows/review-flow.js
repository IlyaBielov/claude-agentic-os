export const meta = {
  name: 'review-flow',
  description: 'One review round of a ticket: the reviewer (two lenses on an L ticket) beside the verify agent running the QA cases on the serve; the verdict counted from code defects only - returns the verdict, the fix items, the review markdown and at most 10 lines (the main loop writes review.md and the fix-list round)',
  whenToUse: 'Step 4 (Review) of the /dev-* flow, launched by /dev-review. The main loop holds the gate (shown only on PARTIAL, a refused fix round or the third round).',
  phases: [
    { title: 'Review', detail: 'reviewer (L: logic+contract ∥ UI+states) beside verify (QA cases: screen · request · DB; real writes through the app, ledgered and cleaned up)' },
  ],
}

// args: { key, ws, tree: '<tree id>', serve: 'http://localhost:<port>', session: '<KEY>', logins: '<per role>',
//         round: <N>, lane: 'S'|'M'|'L', fix: true|false, prevTree: '<the tree the last review judged>',
//         cases: 'all' | '<TC ids, comma-separated — a fix round: its items + the last NOT-RUN>',
//         note: optional — the person's context typed after the KEY (rules/flow-phase-report.md § 6),
//         ledger: optional — db-ledger.sh `status` / `others` lines: rows to clean up first, accounts to mock,
//         design: true when work/<KEY>/design/shots.json exists → the design-check agent runs third, in parallel }
// The verdict (2026-11-01, the rule lives in fix-list.sh too): FAIL only on a code defect — a reviewer's blocking
// finding with a repro (R<n>) or a QA case FAILED (код) (TC<n>). Data and environment are notes. A dead reviewer or
// a verify that ran no P1 case → PARTIAL (the person decides), never PASS.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
if (!A.key || !A.ws || !A.serve) throw new Error('review-flow: key, ws, serve are required')
const KEY = A.key
const WS = A.ws.replace(/\/+$/, '')
const WORK = `${WS}/.claude/work/${KEY}`
const WT = `${WS}/.worktrees/${KEY}`
const NOTE = A.note ? `The person said (binding): ${A.note}\n` : ''
// what db-ledger.sh says before the round: this ticket's rows still open, and accounts another ticket is writing with
const LEDGER = A.ledger ? `The dev-write ledger before this round: ${A.ledger}\n` : ''

const FINDINGS_SCHEMA = {
  type: 'object',
  properties: {
    blocking: {
      type: 'array',
      items: {
        type: 'object',
        properties: { file: { type: 'string' }, line: { type: 'number' }, what: { type: 'string' }, repro: { type: 'string' }, fix: { type: 'string' } },
        required: ['file', 'what', 'repro', 'fix'],
      },
    },
    fixCheck: { type: 'array', items: { type: 'string' } },
    markdown: { type: 'string' },
  },
  required: ['blocking', 'markdown'],
}
const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    cases: {
      type: 'array',
      items: {
        type: 'object',
        properties: { id: { type: 'string' }, verdict: { type: 'string', enum: ['PASS', 'FAILED', 'BLOCKED', 'NOT-RUN'] }, cause: { type: 'string' }, note: { type: 'string' } },
        required: ['id', 'verdict', 'note'],
      },
    },
    fixItems: { type: 'array', items: { type: 'string' } },
    leftovers: { type: 'array', items: { type: 'string' }, description: 'db-ledger rows still open — a write of this round left on dev' },
    blocked: { type: 'string' },
  },
  required: ['cases', 'fixItems'],
}

const DESIGN_SCHEMA = {
  type: 'object',
  properties: { items: { type: 'array', items: { type: 'string', description: 'exactly `- D<n> · код — <screen> <width> — <what> (очікувалось: …)`' } }, notes: { type: 'array', items: { type: 'string' } },
    images: { type: 'array', items: { type: 'string' } }, blocked: { type: 'string' } },
  required: ['items', 'notes'],
}

const range = A.fix
  ? `This is a FIX round: review the delta \`git -C ${WT} diff ${A.prevTree || '<prev tree>'} ${A.tree || '<tree>'}\` and FIRST check every item of the last \`## round\` in ${WORK}/fix-list.md (closed by implement — its items are what this delta fixes).\n`
  : `Review the whole change: \`git -C ${WT} diff origin/main...HEAD\`, \`git -C ${WT} diff\` and the untracked files (\`git -C ${WT} status --porcelain\`).\n`
const LENSES = A.lane === 'L' && !A.fix
  ? [['logic', 'Your lens: logic, the FE↔BE contract, RxJS and state.'], ['ui', 'Your lens: UI states (empty / error / loading), the screens of each AC, accessibility, project rules.']]
  : [['reviewer', '']]

phase('Review')
const [reviews, verify, design] = await Promise.all([
  parallel(LENSES.map(([name, lens]) => () => agent(
    `Ticket ${KEY}. Worktree ${WT}. Work dir ${WORK} (plan.md, ticket.md, qa-cases.md).\n${NOTE}${range}${lens}\n` +
    `${WORK}/implement.md, when it exists, is the implementer's own claims (criteria with their proof, the hazards it says it closed): check the \`### Пастки\` lines and every «НЕ ЗРОБЛЕНО» first — claims, not facts.\n` +
    'Return the schema: `blocking` only for a bug with a repro you can state (else it belongs in the markdown notes); `markdown` = your review.',
    { label: `review:${name}`, phase: 'Review', agentType: 'reviewer', schema: FINDINGS_SCHEMA },
  ))),
  agent(
    `Ticket ${KEY}. Run the QA cases of ${WORK}/qa-cases.md on ${A.serve} — cases: ${A.cases || 'all'}. ` +
    `Browser session: -s=${A.session || KEY}. Round ${A.round || 1}, tree ${A.tree || '-'}. Logins: ${A.logins || '(none passed — return blocked: logins)'}.\n` +
    NOTE + LEDGER + `A case whose \`Запис:\` line creates or changes is done for real through the app, recorded with db-ledger.sh and cleaned up (your § A case that saves); never a direct Mongo write.\n` +
    `Append your round to ${WORK}/verify.md as your instructions say, then return the schema.`,
    { label: 'verify', phase: 'Review', agentType: 'verify', schema: VERIFY_SCHEMA },
  ),
  A.design ? agent(
    `Ticket ${KEY}. Workspace ${WS}. Work dir ${WORK}. Round ${A.round || 1}, tree ${A.tree || '-'}.\n${NOTE}` +
    'Take the «after» shots, run the diff and judge as your instructions say; return the schema.',
    { label: 'design-check', phase: 'Review', agentType: 'design-check', schema: DESIGN_SCHEMA },
  ) : Promise.resolve(null),
])

const live = reviews.filter(Boolean)
const blockers = live.flatMap(r => r.blocking || [])
// one item = one line for fix-list.sh: an agent's newline (a numbered repro, a markdown list) would be refused
const flat = v => String(v == null ? '' : v).replace(/\s*\n\s*/g, ' ').trim()
const rItems = blockers.map((b, i) => `- R${i + 1} · код — \`${flat(b.file)}${b.line ? ':' + b.line : ''}\` — ${flat(b.what)} — відтворення: ${flat(b.repro)} — fix: ${flat(b.fix)}`)
// a QA case counts from its verdict, never from whether verify also shaped a fix item: FAILED + a code cause → an item
const fixFirst = verify ? (verify.fixItems || []).map(l => flat(String(l).split('\n')[0]).replace(/^-?\s*/, '- ')) : []
const failedCode = verify ? verify.cases.filter(c => c.verdict === 'FAILED' && !/дані|data|середовищ|env/i.test(c.cause || '')) : []
const tcItems = failedCode.map(c => {
  const num = (/\d+/.exec(flat(c.id)) || [''])[0]
  const id = num ? `TC${num}` : flat(c.id)
  return fixFirst.find(l => l.startsWith(`- ${id} · код — `)) || `- ${id} · код — ${flat(c.note) || 'кейс не пройшов'}`
})
const notRun = verify ? verify.cases.filter(c => c.verdict === 'NOT-RUN').length : 0
// a write verify made through the app and could not clean up (db-ledger.sh): never a PASS — the person sees it
const leftovers = verify ? (verify.leftovers || []).map(flat).filter(Boolean) : []
// The 2026-11-06 test run returned `D1 · bad — …` (the annotate kind leaked into the tag): normalise the tag, never drop
// an item for its wording — a dropped item would turn a real mismatch into a PASS.
const dItems = design ? (design.items || []).map(l => flat(String(l).split('\n')[0]).replace(/^-?\s*/, '- '))
  .map((l, i) => /^- D\d+/.test(l) ? l.replace(/^- (D\d+)\s*·?\s*[^—]*?—\s*/, '- $1 · код — ') : `- D${i + 1} · код — ${l.slice(2)}`) : []

const reviewMd = `## round ${A.round || 1} · tree ${A.tree || '-'} · ${A.fix ? 'fix delta' : LENSES.length > 1 ? 'two lenses' : 'reviewer'}\n\n` +
  live.map(r => r.markdown).join('\n\n') + (live.length < LENSES.length ? '\n\n🟠 a reviewer returned nothing — that lens is UNREVIEWED\n' : '')

// FAIL only on a code defect; a dead reviewer, a blocked verify or an in-scope case not run → PARTIAL (the person's)
const items = [...tcItems, ...rItems, ...dItems]
const designGap = A.design && (!design || design.blocked)
const verdict = items.length ? 'FAIL'
  : live.length < LENSES.length || !verify || verify.blocked || notRun || designGap || leftovers.length ? 'PARTIAL'
  : 'PASS'

// The main loop writes review.md and the fix-list round (skills/dev-review § 2.5) from `reviewMd` / `items`: a transport
// agent retyping the review inside a heredoc cut it, and the hooks judged its body as commands (audit 2026-11-01).
const vLine = verify
  ? `verify: ${verify.cases.filter(c => c.verdict === 'PASS').length} PASS · ${tcItems.length} FAILED (код) · ${verify.cases.filter(c => c.verdict === 'BLOCKED').length} BLOCKED · ${notRun} не запущено${verify.blocked ? ` · blocked: ${verify.blocked}` : ''}`
  : 'verify: the agent returned nothing'
return {
  verdict: `REVIEW-ROUND: ${verdict}`,
  items,
  reviewMd,
  lines: [
    `review: ${blockers.length} blocking · ${live.length}/${LENSES.length} reviewer(s) back`,
    vLine,
    ...(A.design ? [design ? `design: ${dItems.length} розбіжн. · ${(design.notes || []).length} нотаток${design.blocked ? ` · blocked: ${design.blocked}` : ''}${(design.images || []).length ? ` · ${design.images[0]}` : ''}` : 'design: the agent returned nothing'] : []),
    ...leftovers.slice(0, 2).map(l => `🟠 лишилось на dev: ${l}`.slice(0, 200)),
    ...items.slice(0, 5).map(l => l.slice(0, 200)),
    ...(verify ? verify.cases.filter(c => c.verdict === 'BLOCKED').slice(0, 2).map(c => `🔵 ${c.id} BLOCKED (${c.cause || ''}) — ${c.note}`.slice(0, 200)) : []),
  ].filter(Boolean).slice(0, 10),
}
