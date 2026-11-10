export const meta = {
  name: 'review-flow',
  description: 'One review round of a ticket: the reviewer (two lenses on an L ticket — logic read by Codex, UI by Claude) beside the verify agent running the QA cases on the serve; the verdict counted from code defects only - returns the verdict, the fix items, the review markdown and at most 10 lines (the main loop writes review.md and the fix-list round)',
  whenToUse: 'Step 4 (Review) of the /dev-* flow, launched by /dev-review. The main loop holds the gate (shown only on PARTIAL, a refused fix round or the third round).',
  phases: [
    { title: 'Review', detail: 'reviewer (L: logic+contract — Codex through codex-run.sh, the Claude reviewer when it gives no answer ∥ UI+states) beside verify (QA cases: screen · request · DB; real writes through the app, ledgered and cleaned up)' },
  ],
}

// args: { key, ws, tree: '<tree id>', serve: 'http://localhost:<port>', session: '<KEY>', logins: '<per role>',
//         round: <N>, lane: 'S'|'M'|'L', fix: true|false, prevTree: '<the tree the last review judged>',
//         cases: 'all' | '<TC ids, comma-separated — a fix round: its items + the last NOT-RUN>',
//         note: optional — the person's context typed after the KEY (rules/flow-phase-report.md § 6),
//         ledger: optional — db-ledger.sh `status` / `others` lines: rows to clean up first, accounts to mock,
//         design: true when work/<KEY>/design/shots.json exists → the design-check agent runs third, in parallel,
//         precedents: optional — `claude-db.sh precedent --files <KEY>` lines: what already broke in the plan's files,
//         codex: false → the logic lens on L is read by Claude as before (the default on L is to try Codex),
//         browser: false → the person chose «без браузера» while dev is closed (env/dev-access.sh): verify and
//         design-check are NOT spawned — a round of BLOCKED cases proves nothing — and the round is PARTIAL }
// The verdict (2026-11-01, the rule lives in fix-list.sh too): FAIL only on a code defect — a reviewer's blocking
// finding with a repro (R<n>) or a QA case FAILED (код) (TC<n>). Data and environment are notes. A dead reviewer or
// a verify that ran no P1 case → PARTIAL (the person decides), never PASS.
// The logic lens on L (2026-11-10, os-codex-2026-11-10.md § 3): on the archive Codex found the `?lead_status=` defect
// our round-1 review denied and QA returned 4 days later, so on a full round of an L ticket it REPLACES the Claude
// logic reviewer — through a forwarding agent and codex-run.sh (the allowlist, no write). No answer (off, the limit,
// an error, a dead forwarder) → the Claude reviewer reads that very lens: ONE entry per lens in `live`, so a lens is
// unreviewed (PARTIAL) only when both are dead. S, M and a fix round are untouched.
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

const CX_REVIEW_SCHEMA = {
  type: 'object',
  properties: {
    blocking: { type: 'array', items: { type: 'object', properties: { file: { type: 'string' }, line: { type: 'number' }, what: { type: 'string' }, repro: { type: 'string' }, fix: { type: 'string' } }, required: ['what'] } },
    notes: { type: 'array', items: { type: 'string' } },
    status: { type: 'string', description: 'the LAST line codex-run.sh printed, verbatim' },
  },
  required: ['blocking', 'notes', 'status'],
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

// one item = one line for fix-list.sh: an agent's newline (a numbered repro, a markdown list) would be refused
const flat = v => String(v == null ? '' : v).replace(/\s*\n\s*/g, ' ').trim()
const PRECEDENTS = A.precedents
  ? `In the files of this plan this already broke on earlier tickets (a search over the archive, not rules) — look at those places in the diff first; a line that is not about this change is nothing:\n${A.precedents}\n` : ''
const claudeReview = ([name, lens]) => agent(
  `Ticket ${KEY}. Worktree ${WT}. Work dir ${WORK} (plan.md, ticket.md, qa-cases.md).\n${NOTE}${range}${lens}\n${PRECEDENTS}` +
  `${WORK}/implement.md, when it exists, is the implementer's own claims (criteria with their proof, the hazards it says it closed): check the \`### Пастки\` lines and every «НЕ ЗРОБЛЕНО» first — claims, not facts.\n` +
  'Return the schema: `blocking` only for a bug with a repro you can state (else it belongs in the markdown notes); `markdown` = your review.',
  { label: `review:${name}`, phase: 'Review', agentType: 'reviewer', schema: FINDINGS_SCHEMA },
)
const useCodex = A.lane === 'L' && !A.fix && A.codex !== false
let codex = 'off'        // `<n> blocking` | codex-run.sh's last line | `no answer` | `off`
let codexItems = null    // how many findings its answer carried as it reached this workflow (codex-run.sh `check`)
const codexLogic = async entry => {
  const cx = await agent(
    `Role review-logic, ticket ${KEY}. There is no INPUT block for this role (the script copies its own files). Run once:\n` +
    `bash ${WS}/.claude/scripts/codex/codex-run.sh ${KEY} review-logic --round ${A.round || 1}`,
    { label: 'review:logic (codex)', phase: 'Review', agentType: 'codex-reader', schema: CX_REVIEW_SCHEMA },
  )
  const last = cx ? String(cx.status || '').trim().split('\n').pop() : ''
  if (cx && /^READY/.test(last)) {
    const all = cx.blocking || []
    // a finding with no file or no repro is a note, never a fix item
    const real = all.filter(b => flat(b.file) && flat(b.repro))
    const weak = all.filter(b => !(flat(b.file) && flat(b.repro)))
    codex = `${real.length} blocking`
    codexItems = all.length
    const md = '### logic — codex\n\n#### Blocking\n' +
      (real.length ? real.map(b => `- \`${flat(b.file)}${b.line ? ':' + b.line : ''}\` — ${flat(b.what)} — відтворення: ${flat(b.repro)} — fix: ${flat(b.fix)}`).join('\n') : '- нема') +
      '\n\n#### Notes (not blocking)\n' +
      ([...weak.map(b => `- (без файла або відтворення) ${flat(b.file)} ${flat(b.what)}`), ...(cx.notes || []).map(n => `- ${flat(n)}`)].join('\n') || '- нема')
    return { blocking: real, markdown: md }
  }
  codex = (last || 'no answer').slice(0, 120)
  return claudeReview(entry)   // the same lens, read by Claude — one entry in `live`, not a second one
}

phase('Review')
const [reviews, verify, design] = await Promise.all([
  parallel(LENSES.map(entry => () => (useCodex && entry[0] === 'logic' ? codexLogic(entry) : claudeReview(entry)))),
  A.browser === false ? Promise.resolve(null) : agent(
    `Ticket ${KEY}. Run the QA cases of ${WORK}/qa-cases.md on ${A.serve} — cases: ${A.cases || 'all'}. ` +
    `Browser session: -s=${A.session || KEY}. Round ${A.round || 1}, tree ${A.tree || '-'}. Logins: ${A.logins || '(none passed — return blocked: logins)'}.\n` +
    NOTE + LEDGER + `A case whose \`Запис:\` line creates or changes is done for real through the app, recorded with db-ledger.sh and cleaned up (your § A case that saves); never a direct Mongo write.\n` +
    `Append your round to ${WORK}/verify.md as your instructions say, then return the schema.`,
    { label: 'verify', phase: 'Review', agentType: 'verify', schema: VERIFY_SCHEMA },
  ),
  A.design && A.browser !== false ? agent(
    `Ticket ${KEY}. Workspace ${WS}. Work dir ${WORK}. Round ${A.round || 1}, tree ${A.tree || '-'}.\n${NOTE}` +
    'Take the «after» shots, run the diff and judge as your instructions say; return the schema.',
    { label: 'design-check', phase: 'Review', agentType: 'design-check', schema: DESIGN_SCHEMA },
  ) : Promise.resolve(null),
])

const live = reviews.filter(Boolean)
const blockers = live.flatMap(r => r.blocking || [])
const rItems = blockers.map((b, i) => `- R${i + 1} · код — \`${flat(b.file)}${b.line ? ':' + b.line : ''}\` — ${flat(b.what)} — відтворення: ${flat(b.repro)} — fix: ${flat(b.fix)}`)
// a QA case counts from its verdict, never from whether verify also shaped a fix item: FAILED + a code cause → an item
const fixFirst = verify ? (verify.fixItems || []).map(l => flat(String(l).split('\n')[0]).replace(/^-?\s*/, '- ')) : []
const failedCode = verify ? verify.cases.filter(c => c.verdict === 'FAILED' && !/дані|data|середовищ|env/i.test(c.cause || '')) : []
const tcItems = failedCode.map(c => {
  const num = (/\d+/.exec(flat(c.id)) || [''])[0]
  const id = num ? `TC${num}` : flat(c.id)
  return fixFirst.find(l => l.startsWith(`- ${id} · код — `)) || `- ${id} · код — ${flat(c.note) || 'кейс не пройшов'}`
})
// a case its author saw passing on the OLD code (`База: вже так`): it passed, it proves no criterion
const baseOnly = verify ? verify.cases.filter(c => c.verdict === 'PASS' && /було й до змін/i.test(`${c.cause || ''} ${c.note || ''}`)).length : 0
const notRun = verify ? verify.cases.filter(c => c.verdict === 'NOT-RUN').length : 0
// not one case was actually run (every one BLOCKED): nothing was checked in the browser — never a PASS
const nothingRan = !!verify && verify.cases.length > 0 && !verify.cases.some(c => c.verdict === 'PASS' || c.verdict === 'FAILED')
// a write verify made through the app and could not clean up (db-ledger.sh): never a PASS — the person sees it
const leftovers = verify ? (verify.leftovers || []).map(flat).filter(Boolean) : []
// The 2026-11-06 test run returned `D1 · bad — …` (the annotate kind leaked into the tag): normalise the tag, never drop
// an item for its wording — a dropped item would turn a real mismatch into a PASS.
const dItems = design ? (design.items || []).map(l => flat(String(l).split('\n')[0]).replace(/^-?\s*/, '- '))
  .map((l, i) => /^- D\d+/.test(l) ? l.replace(/^- (D\d+)\s*·?\s*[^—]*?—\s*/, '- $1 · код — ') : `- D${i + 1} · код — ${l.slice(2)}`) : []

const who = useCodex ? ` · logic — ${/ blocking$/.test(codex) ? 'codex' : `claude (codex: ${codex})`} · ui — claude` : ''
const reviewMd = `## round ${A.round || 1} · tree ${A.tree || '-'} · ${A.fix ? 'fix delta' : LENSES.length > 1 ? 'two lenses' + who : 'reviewer'}\n\n` +
  live.map(r => r.markdown).join('\n\n') + (live.length < LENSES.length ? '\n\n🟠 a reviewer returned nothing — that lens is UNREVIEWED\n' : '')

// FAIL only on a code defect; a dead reviewer, a blocked verify or an in-scope case not run → PARTIAL (the person's)
const items = [...tcItems, ...rItems, ...dItems]
const designGap = A.design && A.browser !== false && (!design || design.blocked)
const verdict = items.length ? 'FAIL'
  : live.length < LENSES.length || !verify || verify.blocked || notRun || nothingRan || designGap || leftovers.length ? 'PARTIAL'
  : 'PASS'

// The main loop writes review.md and the fix-list round (skills/dev-review § 2.5) from `reviewMd` / `items`: a transport
// agent retyping the review inside a heredoc cut it, and the hooks judged its body as commands (audit 2026-11-01).
const vLine = verify
  ? `verify: ${verify.cases.filter(c => c.verdict === 'PASS').length} PASS${baseOnly ? ` (${baseOnly} — було й до змін)` : ''} · ${tcItems.length} FAILED (код) · ${verify.cases.filter(c => c.verdict === 'BLOCKED').length} BLOCKED · ${notRun} не запущено${verify.blocked ? ` · blocked: ${verify.blocked}` : ''}`
  : A.browser === false ? 'verify: не запускався — dev закритий, людина обрала «без браузера»' : 'verify: the agent returned nothing'
return {
  verdict: `REVIEW-ROUND: ${verdict}`,
  items,
  reviewMd,
  codex,
  codexItems,
  lines: [
    `review: ${blockers.length} blocking · ${live.length}/${LENSES.length} reviewer(s) back${who}`,
    vLine,
    ...(A.design && A.browser !== false ? [design ? `design: ${dItems.length} розбіжн. · ${(design.notes || []).length} нотаток${design.blocked ? ` · blocked: ${design.blocked}` : ''}${(design.images || []).length ? ` · ${design.images[0]}` : ''}` : 'design: the agent returned nothing'] : []),
    ...leftovers.slice(0, 2).map(l => `🟠 лишилось на dev: ${l}`.slice(0, 200)),
    ...items.slice(0, 5).map(l => l.slice(0, 200)),
    ...(verify ? verify.cases.filter(c => c.verdict === 'BLOCKED').slice(0, 2).map(c => `🔵 ${c.id} BLOCKED (${c.cause || ''}) — ${c.note}`.slice(0, 200)) : []),
  ].filter(Boolean).slice(0, 10),
}
