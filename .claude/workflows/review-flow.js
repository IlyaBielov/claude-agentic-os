export const meta = {
  name: 'review-flow',
  description: 'One review round of a ticket: the reviewer (two lenses on an L ticket) beside the verify agent running the QA cases on the serve; review.md appended, the verdict counted from code defects only, the fix-list round written by fix-list.sh - returns the verdict and at most 10 lines',
  whenToUse: 'Step 4 (Review) of the /dev-* flow, launched by /dev-review. The main loop holds the gate (shown only on PARTIAL, a refused fix round or the third round).',
  phases: [
    { title: 'Review', detail: 'reviewer (L: logic+contract ∥ UI+states) beside verify (QA cases: screen · request · DB)' },
    { title: 'Round', detail: 'one transport agent: review.md appended, fix-list.sh round on a FAIL' },
  ],
}

// args: { key, ws, tree: '<tree id>', serve: 'http://localhost:<port>', session: '<KEY>', logins: '<per role>',
//         round: <N>, lane: 'S'|'M'|'L', fix: true|false, prevTree: '<the tree the last review judged>',
//         cases: 'all' | '<TC ids, comma-separated — a fix round: the failed ones and the ones the fix touched>' }
// The verdict (2026-11-01, the rule lives in fix-list.sh too): FAIL only on a code defect — a reviewer's blocking
// finding with a repro (R<n>) or a QA case FAILED (код) (TC<n>). Data and environment are notes. A dead reviewer or
// a verify that ran no P1 case → PARTIAL (the person decides), never PASS.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
if (!A.key || !A.ws || !A.serve) throw new Error('review-flow: key, ws, serve are required')
const KEY = A.key
const WS = A.ws.replace(/\/+$/, '')
const WORK = `${WS}/.claude/work/${KEY}`
const WT = `${WS}/.worktrees/${KEY}`
const SCRIPTS = `${WS}/.claude/scripts`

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
    blocked: { type: 'string' },
  },
  required: ['cases', 'fixItems'],
}
const LINE_SCHEMA = { type: 'object', properties: { lines: { type: 'array', items: { type: 'string' } } }, required: ['lines'] }

const range = A.fix
  ? `This is a FIX round: review the delta \`git -C ${WT} diff ${A.prevTree || '<prev tree>'} ${A.tree || '<tree>'}\` and FIRST check every item of the last \`## round\` in ${WORK}/fix-list.md (closed by implement — its items are what this delta fixes).\n`
  : `Review the whole change: \`git -C ${WT} diff origin/main...HEAD\`, \`git -C ${WT} diff\` and the untracked files (\`git -C ${WT} status --porcelain\`).\n`
const LENSES = A.lane === 'L' && !A.fix
  ? [['logic', 'Your lens: logic, the FE↔BE contract, RxJS and state.'], ['ui', 'Your lens: UI states (empty / error / loading), the screens of each AC, accessibility, project rules.']]
  : [['reviewer', '']]

phase('Review')
const [reviews, verify] = await Promise.all([
  parallel(LENSES.map(([name, lens]) => () => agent(
    `Ticket ${KEY}. Worktree ${WT}. Work dir ${WORK} (plan.md, ticket.md, qa-cases.md).\n${range}${lens}\n` +
    'Return the schema: `blocking` only for a bug with a repro you can state (else it belongs in the markdown notes); `markdown` = your review.',
    { label: `review:${name}`, phase: 'Review', agentType: 'reviewer', schema: FINDINGS_SCHEMA },
  ))),
  agent(
    `Ticket ${KEY}. Run the QA cases of ${WORK}/qa-cases.md on ${A.serve} — cases: ${A.cases || 'all'}. ` +
    `Browser session: -s=${A.session || KEY}. Round ${A.round || 1}, tree ${A.tree || '-'}. Logins: ${A.logins || '(none passed — return blocked: logins)'}.\n` +
    `Append your round to ${WORK}/verify.md as your instructions say, then return the schema.`,
    { label: 'verify', phase: 'Review', agentType: 'verify', schema: VERIFY_SCHEMA },
  ),
])

const live = reviews.filter(Boolean)
const blockers = live.flatMap(r => r.blocking || [])
const rItems = blockers.map((b, i) => `- R${i + 1} · код — \`${b.file}${b.line ? ':' + b.line : ''}\` — ${b.what} — відтворення: ${b.repro} — fix: ${b.fix}`)
const tcItems = verify ? (verify.fixItems || []).filter(l => /^- TC\d+ · код — /.test(l)) : []
const p1NotRun = verify ? verify.cases.filter(c => c.verdict === 'NOT-RUN').length : 0

const reviewMd = `## round ${A.round || 1} · tree ${A.tree || '-'} · ${A.fix ? 'fix delta' : LENSES.length > 1 ? 'two lenses' : 'reviewer'}\n\n` +
  live.map(r => r.markdown).join('\n\n') + (live.length < LENSES.length ? '\n\n🟠 a reviewer returned nothing — that lens is UNREVIEWED\n' : '')

let verdict = rItems.length || tcItems.length ? 'FAIL'
  : live.length < LENSES.length || !verify || verify.blocked || p1NotRun ? 'PARTIAL'
  : 'PASS'

phase('Round')
const items = [...tcItems, ...rItems]
const round = await agent(
  'Transport only — no judgement. Run these Bash calls in order and return `lines` = the LAST line of each, verbatim:\n' +
  `1. append to ${WORK}/review.md:\n\`\`\`\ncat >> ${WORK}/review.md <<'__REVIEW_MD_END__'\n${reviewMd}\n__REVIEW_MD_END__\necho appended\n\`\`\`\n` +
  (verdict === 'FAIL'
    ? `2. \`\`\`\nbash ${SCRIPTS}/check/fix-list.sh ${KEY} round --from review <<'__ITEMS_END__'\n${items.join('\n')}\n__ITEMS_END__\n\`\`\`\n`
    : ''),
  { label: 'round', phase: 'Round', model: 'haiku', effort: 'low', schema: LINE_SCHEMA },
)
const fixLine = verdict === 'FAIL' ? ((round && round.lines[1]) || 'the transport died — fix-list round NOT written') : ''
if (verdict === 'FAIL' && /^REFUSED: cap/.test(fixLine)) verdict = 'CAP'

const vLine = verify
  ? `verify: ${verify.cases.filter(c => c.verdict === 'PASS').length} PASS · ${tcItems.length} FAILED (код) · ${verify.cases.filter(c => c.verdict === 'BLOCKED').length} BLOCKED · ${p1NotRun} не запущено${verify.blocked ? ` · blocked: ${verify.blocked}` : ''}`
  : 'verify: the agent returned nothing'
return {
  verdict: `REVIEW-ROUND: ${verdict}`,
  items,
  lines: [
    `review: ${blockers.length} blocking · ${live.length}/${LENSES.length} reviewer(s) back`,
    vLine,
    fixLine ? `fix-list: ${fixLine}` : '',
    ...items.slice(0, 5).map(l => l.slice(0, 200)),
    ...(verify ? verify.cases.filter(c => c.verdict === 'BLOCKED').slice(0, 2).map(c => `🔵 ${c.id} BLOCKED (${c.cause || ''}) — ${c.note}`.slice(0, 200)) : []),
  ].filter(Boolean).slice(0, 10),
}
