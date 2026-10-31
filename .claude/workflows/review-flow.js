export const meta = {
  name: 'review-flow',
  description: 'One review round of a ticket: the code review (panel or one reviewer) beside the browser verify, the verify round closed by the ledger, the verdict counted, review.md and the fix-list round written by scripts - returns the verdict and at most 10 lines',
  whenToUse: 'Step 4 (Review) of the /dev-* flow, launched by /dev-review once the round is open (ac-ledger.sh open). The main loop settles the findings (skills/dev-review/procedure.md § 4) and holds the gate.',
  phases: [
    { title: 'Review', detail: 'review-panel.js (a full round over 4 files or 200 lines) or ONE reviewer (a small full round, every fix round) — none on a proof or verify-only round' },
    { title: 'Verify', detail: 'waits for the serve, then verify-flow.js on the open round; its temporary-edit rows once the code review has returned' },
    { title: 'Round', detail: 'ac-ledger.sh close · review-bundle.sh --check · wf-result.sh review-md · on a FAIL fix-list.sh round — one transport agent, scripts only' },
    { title: 'Save', detail: 'the single reviewer\'s result → work/<KEY>/review.result.json (wf-result.sh)' },
  ],
}

// ── args ────────────────────────────────────────────────────────────────────
// { key, ws: workspace root (absolute), tree: '<review-bundle TREE=>', bundle: '<BUNDLE=>',
//   review: 'panel' | 'reviewer' | 'none'   — skills/dev-review/procedure.md § Round type + § 2a decide it,
//   panel: { …review-panel.js args: bundle, worktree, base, extensions, hasSpecsRed, hasSpecTamper, hasScenarios,
//            capabilitySpec, ticket, plan, key, scope },
//   reviewer: { fix: true|false, prevTree: '<the tree the last review judged — a fix round>', files: [<abs ticket.md,
//            plan.md, scenarios.md, specs.red.md, spec-tamper.md that exist>] },
//   verify: { …verify-flow.js args: key, ws, serve, backends, logins, design, author, suite, vocabulary, budget } | null
//            — null when the open round has no ⏳ row and none owed a test (the round is closed alone),
//   close: true — run `ac-ledger.sh close` after verify (default true) }
// The procedure is skills/dev-review's, moved here verbatim where it is mechanical; the judgment (settling a
// finding, the red-proof, the gate) stays the main loop's. The workflow never decides the verify verdict: the
// ledger's `close` counts it from the rows.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
if (!A.key || !A.ws) throw new Error('review-flow: `key` and `ws` are required')
const KEY = A.key
const WS = A.ws.replace(/\/+$/, '')
const WORK = `${WS}/.claude/work/${KEY}`
const WT = `${WS}/.worktrees/${KEY}`
const MODE = A.review || 'none'
const SCRIPTS = `${WS}/.claude/scripts`
const TRANSPORT = { model: 'haiku', effort: 'low' }

// ── short return (os-rebuild 3.3) ───────────────────────────────────────────
// The full result goes to work/<KEY>/<kind>.result.json — a workflow has no filesystem, so a transport agent
// writes it and scripts/check/wf-result.sh checks the copy against this checksum — and the main loop gets
// `{ verdict, file, lines }` (≤ 10 lines) and reads any other field from the file with jq. A copy that does
// not match is never a result: the full result then rides inline as `full`, as before.
const SAVE_SCHEMA = { type: 'object', properties: { line: { type: 'string' } }, required: ['line'] }
const djb2 = s => { let h = 5381; for (let i = 0; i < s.length; i++) h = (Math.imul(h, 33) + s.charCodeAt(i)) >>> 0; return h }
async function shortReturn(ws, key, kind, full, verdict, lines, extra) {   // extra: a few small fields a caller branches on
  const out = { verdict, file: null, lines: (lines || []).filter(Boolean).slice(0, 10).map(l => String(l).slice(0, 240)), ...(extra || {}) }
  if (!ws || !key) return { ...out, full }
  const json = JSON.stringify(full)
  const dir = `${ws}/.claude/work/${key}/.wf`
  const res = await agent(
    `Transport only — no judgement. 1) \`mkdir -p ${dir}\`. 2) Write the text between the BEGIN and END marker lines to ` +
    `\`${dir}/${kind}.json\` with the Write tool EXACTLY as given — character for character, no reformatting, nothing added or dropped. ` +
    `3) Run \`bash ${ws}/.claude/scripts/check/wf-result.sh ${key} save ${kind} ${dir}/${kind}.json --sum ${djb2(json)} --len ${json.length}\` ` +
    `(one Bash call). Return line = its last line, verbatim.\n----- BEGIN -----\n${json}\n----- END -----`,
    { label: `save:${kind}`, phase: 'Save', model: 'haiku', effort: 'low', schema: SAVE_SCHEMA },
  )
  if (res && /^SAVED: /.test(res.line || '')) return { ...out, file: `${ws}/.claude/work/${key}/${kind}.result.json` }
  return { ...out, lines: [...out.lines.slice(0, 9), `🟠 result not saved (${res ? res.line : 'the transport agent died'}) — the full result is inline`], full }
}

// ── the single reviewer (skills/dev-review/procedure.md § 2a, verbatim) ─────
// Its findings in review-panel's shape, so fix-list.sh and wf-result.sh read one format; a blocker of the single
// reviewer has no refuter — it counts as confirmed, as it always did.
const REVIEWER_SCHEMA = {
  type: 'object',
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          severity: { type: 'string', enum: ['blocking', 'non-blocking', 'pre-existing'] },
          file: { type: 'string' }, line: { type: 'number' }, summary: { type: 'string' }, rationale: { type: 'string' },
          failingInput: { type: 'string' }, suggestedFix: { type: 'string' },
        },
        required: ['severity', 'file', 'summary', 'rationale'],
      },
    },
    reproRecheck: { type: 'array', items: { type: 'string' }, description: 'a fix round: one per failing-input line — `<file:line> — fixed | still failing | cannot tell — why`' },
    markdown: { type: 'string', description: 'the review as you would write it: findings ranked, ### Repro re-check on a fix round' },
  },
  required: ['findings', 'markdown'],
}
async function singleReviewer() {
  const R = A.reviewer || {}
  const files = (R.files || []).map(f => `- ${f}`).join('\n')
  const r = await agent(
    `Review the ticket ${KEY}'s change. The repo: ${WT}. Base: origin/main. The bundle: ${A.bundle} (read its MANIFEST.md first).\n` +
    `Ticket artifacts:\n${files || '- (none passed)'}\n` +
    (R.fix
      ? `This is a FIX round: the delta is \`git -C ${WT} diff ${R.prevTree || '<prev TREE>'} ${A.tree || '<this TREE>'}\`. FIRST trace every ` +
        '`failing-input` line of the fix round (work/<KEY>/fix-list.md, the last round) through the new code (`### Repro re-check`: fixed · still ' +
        'failing · cannot tell); raise only blocking findings the delta caused.\n'
      : 'A small full round: review the whole diff.\n') +
    'Return the findings in the schema (severity, file, line, summary, rationale, failingInput, suggestedFix) and the review as markdown.',
    { label: 'review:reviewer', phase: 'Review', agentType: 'reviewer', schema: REVIEWER_SCHEMA },
  )
  if (!r) return { verdict: 'REVIEW: GAPS', file: null, lines: ['the reviewer returned nothing — the code is UNREVIEWED, not clean'], blocking: 0, unverifiedBlocking: 0, coverageGaps: 1 }
  const findings = (r.findings || []).map(f => f.severity === 'blocking' ? { ...f, verdict: { isReal: true, reasoning: 'single reviewer (no refuter)' } } : { ...f, verdict: null })
  const blocking = findings.filter(f => f.severity === 'blocking').length
  const full = {
    blocking, total: findings.length, unrefuted: findings.filter(f => f.severity === 'non-blocking').length, unverified: 0,
    preExisting: findings.filter(f => f.severity === 'pre-existing').length, refutedCount: 0, coverageGaps: [],
    findings, reproRecheck: r.reproRecheck || [],
    markdown: `## Review (one reviewer${R.fix ? ' · fix delta' : ''})\n\n${r.markdown || ''}`,
  }
  const lines = [
    `blocking ${blocking} · non-blocking ${full.unrefuted} · pre-existing ${full.preExisting}`,
    ...findings.filter(f => f.severity === 'blocking').slice(0, 6).map(f => `🔴 ${f.file}${f.line ? ':' + f.line : ''} — ${String(f.summary).slice(0, 150)}`),
    ...(r.reproRecheck || []).filter(x => !/— fixed\b/.test(x)).slice(0, 2).map(x => `repro: ${String(x).slice(0, 150)}`),
  ]
  return shortReturn(WS, KEY, 'review', full, `REVIEW: ${blocking ? 'FAIL' : 'PASS'}`, lines, { blocking, unverifiedBlocking: 0, coverageGaps: 0 })
}

// ── Review ∥ Verify ─────────────────────────────────────────────────────────
const LINE_SCHEMA = { type: 'object', properties: { lines: { type: 'array', items: { type: 'string' } } }, required: ['lines'] }
const reviewP = (async () => {
  if (MODE === 'panel') { phase('Review'); return workflow({ scriptPath: `${WS}/.claude/workflows/review-panel.js` }, { ...(A.panel || {}), key: KEY }) }
  if (MODE === 'reviewer') { phase('Review'); return singleReviewer() }
  return null
})().catch(e => ({ verdict: 'REVIEW: GAPS', file: null, lines: [`the review threw: ${String(e && e.message || e).slice(0, 200)}`], blocking: 0, unverifiedBlocking: 0, coverageGaps: 1 }))

const verifyP = (async () => {
  if (!A.verify) return null
  phase('Verify')
  // «once the restarted serve answers» — the code review does not wait for it, only the drivers do
  if (A.verify.serve) {
    await agent(
      `Transport only. Run \`timeout 300 bash -c 'until curl -s -o /dev/null ${A.verify.serve}; do sleep 5; done'; echo "exit $?"\` (one Bash call, timeout 320000). Return lines = its output.`,
      { label: 'verify:serve', phase: 'Verify', ...TRANSPORT, schema: LINE_SCHEMA },
    )
  }
  return workflow({ scriptPath: `${WS}/.claude/workflows/verify-flow.js` }, { ...A.verify, key: KEY, ws: WS })
})().catch(e => ({ verdict: 'VERIFY: threw', file: null, lines: [`verify-flow threw: ${String(e && e.message || e).slice(0, 200)}`], editRows: [], pending: 0 }))

const review = await reviewP
let verify = await verifyP
// temporary-edit check rows: only once the code review has returned (it may still read the worktree)
let edits = null
if (verify && (verify.editRows || []).length) {
  phase('Verify')
  edits = await workflow({ scriptPath: `${WS}/.claude/workflows/verify-flow.js` },
    { ...A.verify, key: KEY, ws: WS, only: 'check-edits', editRows: verify.editRows })
    .catch(e => ({ verdict: `CHECK-EDITS: threw — ${String(e && e.message || e).slice(0, 120)}`, lines: [] }))
}

// ── Round: the ledger closes verify, scripts write review.md and the fix-list round ──
phase('Round')
const ROUND_SCHEMA = {
  type: 'object',
  properties: { close: { type: 'string' }, bundle: { type: 'string' }, reviewMd: { type: 'string' } },
  required: ['close', 'bundle', 'reviewMd'],
}
const reviewSaved = review && review.file
const cmds = [
  A.close === false ? null : `close: \`bash ${SCRIPTS}/check/ac-ledger.sh ${KEY} close\``,
  review && A.bundle ? `bundle: \`bash ${SCRIPTS}/check/review-bundle.sh --check ${A.bundle}\`` : null,
].filter(Boolean)
const round = await agent(
  'Transport only — no judgement, no edits. Run each command below in its own Bash call, in this order, and return the LAST line ' +
  'of each verbatim in its field (a command not listed → "skipped"):\n' + cmds.map(c => `- ${c}`).join('\n') +
  (reviewSaved
    ? `\n- reviewMd: ONLY when the bundle line says FRESH: \`bash ${SCRIPTS}/check/wf-result.sh ${KEY} review-md --tree ${A.tree || '-'} --label ${MODE}\` — else "skipped (bundle not fresh)"`
    : '\n- reviewMd: "skipped"'),
  { label: 'round:close', phase: 'Round', ...TRANSPORT, schema: ROUND_SCHEMA },
)
const closeLine = round ? round.close : 'the transport agent died — the round is NOT closed'
const stale = round && /STALE/.test(round.bundle || '')
const vv = /CLOSED: .*\b(PASS|FAIL|PARTIAL)\b/.exec(closeLine || '')
const verifyVerdict = vv ? vv[1] : (A.close === false ? 'NOT-CLOSED' : 'UNKNOWN')

// the verdict, counted (procedure.md § 3.3): FAIL on a FAILED row, a confirmed 🔴, a ⚠ unverified blocker; PARTIAL on
// ⏳ rows; a dead finder / reviewer is a gap, never clean
const blockers = review ? (review.blocking || 0) + (review.unverifiedBlocking || 0) : 0
let verdict = stale ? 'STALE'
  : verifyVerdict === 'FAIL' || blockers > 0 ? 'FAIL'
  : verifyVerdict === 'PARTIAL' || verifyVerdict === 'UNKNOWN' ? 'PARTIAL'
  : 'PASS'

let fixLine = null
if (verdict === 'FAIL') {
  const fl = await agent(
    `Transport only. Run \`bash ${SCRIPTS}/check/fix-list.sh ${KEY} round --from review` +
    `${reviewSaved ? ` --review ${WORK}/review.result.json` : ''}${verifyVerdict === 'FAIL' ? ' --verify' : ''}\` (one Bash call). Return lines = its last line, verbatim.`,
    { label: 'round:fix-list', phase: 'Round', ...TRANSPORT, schema: LINE_SCHEMA },
  )
  fixLine = fl && fl.lines.length ? fl.lines[fl.lines.length - 1] : 'the fix-list transport died — write the round by hand (fix-list.sh round)'
}

const gaps = (review ? review.coverageGaps || 0 : 0)
return {
  verdict: `REVIEW-ROUND: ${verdict}`,
  file: reviewSaved ? `${WORK}/review.result.json` : null,
  files: { review: review ? review.file : null, verify: verify ? verify.file : null, reviewMd: `${WORK}/review.md`, verifyMd: `${WORK}/verify.md`, fixList: fixLine ? `${WORK}/fix-list.md` : null },
  lines: [
    review ? `${review.verdict} — ${(review.lines || [])[0] || ''}` : 'review: none this round',
    verify ? `${verify.verdict} — ${(verify.lines || [])[0] || ''}` : 'verify: no workflow this round',
    `close: ${closeLine}`,
    round ? `bundle: ${round.bundle} · review.md: ${round.reviewMd}` : '',
    fixLine ? `fix-list: ${fixLine}` : '',
    edits ? `edits: ${edits.verdict}` : '',
    gaps ? `🟠 coverage gaps: ${gaps} — a dimension unreviewed, never clean` : '',
    ...((review && review.lines) || []).slice(1, 4),
  ].filter(Boolean).slice(0, 10).map(l => String(l).slice(0, 240)),
  stale, blockers, verifyVerdict, gaps,
  ...(review && review.full ? { reviewFull: review.full } : {}),
  ...(verify && verify.full ? { verifyFull: verify.full } : {}),
}
