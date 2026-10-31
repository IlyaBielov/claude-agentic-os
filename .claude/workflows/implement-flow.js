export const meta = {
  name: 'implement-flow',
  description: 'Implement a ticket criterion by criterion: RED specs once, then a fresh implementer per AC until fe-check ac <n> is green and a critic finds every step built, then tsc · lint · suite · build',
  whenToUse: 'Step 3 (Implement) of the /dev-* flow, launched by /dev-implement. The main loop checks the result with scripts and chains into /dev-review.',
  phases: [
    { title: 'Red', detail: 'one spec-author writes the failing specs of the unit scenarios still without a test, runs them, freezes them' },
    { title: 'Green', detail: 'one fresh implementer per criterion, in the plan order; done = fe-check ac <n> PASS' },
    { title: 'Epochs', detail: 'EPOCHS=1 instead of Green: Foundation as epoch 0, then 2–3 criteria an epoch, each in its own tree; every patch checked alone on the base (epoch.sh verify), the best non-conflicting set merged, the rest corrected; ≤ 8 epochs' },
    { title: 'After-green', detail: 'EPOCHS=1: the non-★ unit rows written on the finished code by the spec-author, proven red on origin/main (spec-tamper prove-new --after-green)' },
    { title: 'Critic', detail: 'after each Green PASS a read-only critic checks every step / fix item of the criterion against the tree and the evidence; gaps → one revise, then one re-check' },
    { title: 'Check', detail: 'scan · fe-check fix gate (tsc · lint · suite · build); a red step is fixed and the gate re-run; a red spec the plan changes is rewritten' },
    { title: 'Save', detail: 'the full result → work/<KEY>/implement.result.json (wf-result.sh); the main loop gets verdict + ≤ 10 lines' },
  ],
}

// ── args ────────────────────────────────────────────────────────────────────
// { key: 'ISTL-1234',
//   ws: workspace root (absolute), worktree: <ws>/.worktrees/<KEY>, work: <ws>/.claude/work/<KEY>,
//   serve: 'http://localhost:<port>' (optional),
//   acs: [{ n: 1, title: '…', units: true|false, red: true|false,
//           fix: ['- AC1 · 🔴 `a.ts:12` — … — fix: …\n  - failing-input `a.ts:12`: …', …] }, …]
//        — `units`: the criterion has unit rows (else `ac <n>` proves nothing: done = its group built, files listed);
//          each fix item is ONE string WITH its indented sub-lines (failing-input · repro: · expect: · departs)
//        — the plan's criteria of this round, in the plan's order. `red`: it has unit scenarios
//        whose spec does not exist yet, or a retry whose Red stage stopped on it. `fix`: a fix round's items
//        for it, or a retry's stop items (`- AC<n> · 🔴 red: …` go to the spec-author, the rest ride with the
//        plan group); omit on a first round; a criterion with no work this round is left out,
//   planned: (optional) basenames plan.md Scope/Steps + MODIFIED/REMOVED Targets name — else a scout reads them on a stillRed,
//   outdated: main specs the «Спек застарів» spawn rewrote — a first freeze skips them (judged against origin/main),
//   ownFix: `own ·` fix items with no criterion in `acs` to ride with — one implementer runs them before Check,
//   checkFix: `own ·` items naming a failed tsc / lint / build step (no spec) — the Check agent fixes them first,
//   missing: every ac-specs `!` / `?` line (`AC<n>\t…` and `own\t…`) — unit rows still without a test, by name
//        (`own`: the older name, read when `missing` is absent),
//   retry: true on a retry after a stop — every criterion gets its plan group, the stop items appended,
//   foundation: true when plan.md has a `#### Foundation` group (first round, or a retry before any criterion passed),
//   frozen: true when work/<KEY>/specs.red/.meta exists — a later round adds to the frozen set (`accept`)
//        instead of re-freezing everything (`snapshot` would make a spec weakened earlier the reference),
//   slices: (optional, PLAN_BUDGET — plan.md `### Slices` the person approved at the Plan gate) [{ name: 'S1 «…»',
//        acs: [n…] }, …] in build order: Green runs slice by slice — a slice's criteria in its order, then `ac` on every
//        criterion built so far before the next slice starts; a criterion in no slice runs after them. Absent → the
//        plan order, as before (os-rebuild step 2.8; step 4's epochs run inside a slice),
//   epochs: (optional, EPOCHS=1 — os-rebuild step 4, rationale/epochs.md) true → Red writes only the ★ unit rows, the
//        Epochs stage replaces Green (lib/epoch.sh), After-green writes the rest; absent → the Green path, unchanged,
//   epochPar: (optional, epochs) criteria searched at once, 1–3 (default 2; res-guard's tree cap has the last word),
//   micro: (optional, MICRO_ROUNDS=1 — os-rebuild 5.1, launched by review-flow.js only) { n, items: [fix item strings of
//        fix-list.md `## micro <n>`], since: '<the tree the review judged>' } → no Red, no Green, no critic, no Check: ONE
//        implementer fixes the items in the worktree, then `ac-ledger.sh plan --touched --since` names the touched
//        criteria and only their ★ unit rows run (`fe-check ac <n>` with AC_SPECS_HEADLINE_ONLY=1); a runtime ★ is the
//        full round's after the last micro fix. Returns IMPLEMENT: micro PASS | FAIL (kind implement-micro); `acs` may be [],
//   acs[].ui: (optional, epochs) the criterion has a «design-check PASS» check row → design-check.sh before its critic,
//        and the first one's contact sheet (os-rebuild 4.6–4.7) }
//
// WHY. One agent on a whole ticket fills its context and stops half way; a criterion at a time,
// each in a fresh context, with the verdict from fe-check (a script) and not from the agent's
// own words, cannot skip one and cannot call red green. Author ≠ implementer: the RED specs are
// written once, by a separate agent, and frozen before any feature code (rules/flow-tdd-bdd.md).
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
for (const k of ['key', 'ws', 'worktree', 'work', 'acs']) {
  if (!A[k]) throw new Error(`implement-flow: \`${k}\` arg is required`)
}
const KEY = A.key
// slices reorder Green only; every other stage reads A.acs as given
const SLICES = Array.isArray(A.slices) && A.slices.length > 0 ? A.slices : null
const SLICE_OF = new Map(SLICES ? SLICES.flatMap((sl, si) => (sl.acs || []).map(n => [n, si])) : [])
const GREEN_ORDER = SLICES
  ? [...A.acs].sort((a, b) => (SLICE_OF.get(a.n) ?? SLICES.length) - (SLICE_OF.get(b.n) ?? SLICES.length)
      || (SLICES[SLICE_OF.get(a.n)]?.acs || []).indexOf(a.n) - (SLICES[SLICE_OF.get(b.n)]?.acs || []).indexOf(b.n))
  : A.acs
const WORK = A.work
const TREE = A.worktree
const FE_CHECK = `bash ${A.ws}/.claude/scripts/check/fe-check.sh ${KEY}`
const EPOCHS = A.epochs === true || A.epochs === 1 || A.epochs === '1'
const EPOCH = `bash ${A.ws}/.claude/scripts/lib/epoch.sh ${KEY}`
const DESIGN = `bash ${A.ws}/.claude/scripts/check/design-check.sh ${KEY}`
// a script run by a transport agent — a workflow has no shell; the script's last line is the verdict (READY: <json>)
const SH_SCHEMA = { type: 'object', properties: { last: { type: 'string' }, out: { type: 'array', items: { type: 'string' } } }, required: ['last', 'out'] }
async function sh(cmd, label, ph, again) {
  const r = await agent(
    `Transport only — no judgement, no other command. Run \`${cmd}\` as ONE plain Bash call with \`timeout: 600000\` ` +
      '(never `run_in_background`)' + (again ? '; while its last line starts with `AGAIN:` run the SAME command again, at most 4 times' : '') +
      '. Return `last` = its last line, verbatim, and `out` = its last 12 lines, verbatim.',
    { label, phase: ph, model: 'haiku', effort: 'low', schema: SH_SCHEMA },
  )
  return r || { last: 'ERROR: the transport agent returned nothing', out: [] }
}
const readyJson = (r) => { const m = /^READY: (\{.*\})\s*$/.exec((r && r.last) || ''); if (!m) return null; try { return JSON.parse(m[1]) } catch { return null } }
const ONE_CALL =
  'Every check is ONE plain Bash call with `timeout: 600000` — never `run_in_background`, never a ' +
  '`sleep` / `until` / `pgrep` wait loop. `RESULT: TIMEOUT` twice → stop and report.'
const INPUTS =
  `Ticket ${KEY}. Worktree (write code here only): ${TREE}. Read ${WORK}/plan.md (start from its ` +
  '`## Brief`: the binding rules and the `### Index` file:line rows — read exactly the rule files it ' +
  `names) and ${WORK}/scenarios.md (the approved contract + spec map). The user's standing decisions: ` +
  `the \`user-context\` section of ${WORK}/research.md, when it has one.`

const RED_SCHEMA = {
  type: 'object',
  properties: {
    files: { type: 'array', items: { type: 'string' }, description: 'spec files written or changed' },
    red: { type: 'number' }, green: { type: 'number' },
    setupErrors: { type: 'array', items: { type: 'string' }, description: 'specs still failing on setup / import / compile, with the error' },
    unspecced: { type: 'array', items: { type: 'string' }, description: 'unit scenarios left without a sound red spec, each with why' },
    snapshot: { type: 'string', description: 'the last line of spec-tamper.sh snapshot / accept (SNAPSHOT: … / ACCEPTED: …), lint count included' },
    regressionLeft: { type: 'array', items: { type: 'string' }, description: 'fix round: regression tests not written — they cannot run red before the fix (e.g. need an API only the fix adds), each with why' },
    prove: { type: 'string', description: 'verbatim: for rewritten specs spec-tamper `prove-new`\'s line for EACH rewritten file with its «red scenarios on origin/main» line (run BEFORE the freeze); and EVERY «<file> vs …: …» line `accept` printed (frozen copy or origin/main); empty otherwise' },
  },
  required: ['files', 'red', 'green', 'setupErrors', 'unspecced', 'snapshot'],
}
const AC_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['PASS', 'FAIL', 'STOPPED'] },
    lastResult: { type: 'string', description: 'the last `fe-check … ac <n>` RESULT line, verbatim' },
    files: { type: 'array', items: { type: 'string' } },
    fixed: { type: 'array', items: { type: 'string' }, description: 'fix round: each item — fixed / not fixed + why' },
    evidence: { type: 'array', items: { type: 'string' }, description: 'one per plan step / fix item: `file:line` of the code that does it, or — for work that leaves no code (a command, a measurement, «nothing changed») — the exact command run and its last output lines, verbatim' },
    stopReason: { type: 'string', description: 'STOPPED/FAIL: what blocks it — a wrong spec, a plan gap, an error' },
    notes: { type: 'array', items: { type: 'string' }, description: 'the refactor line, drift you did not make, what the reviewer should look at' },
  },
  required: ['verdict', 'lastResult', 'files', 'fixed', 'evidence', 'stopReason', 'notes'],
}
const CRITIC_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['OK', 'GAPS'] },
    items: { type: 'array', items: { type: 'string' }, description: 'one per step / item: `<step or item> — done|not-done|unproven|gaming|departs — <file:line or evidence>`' },
    gaps: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          kind: { type: 'string', enum: ['not-done', 'unproven', 'gaming', 'departs'] },
          item: { type: 'string' }, where: { type: 'string' }, what: { type: 'string' }, done: { type: 'string', description: 'what done looks like' },
        },
        required: ['kind', 'item', 'where', 'what', 'done'],
      },
    },
    notes: { type: 'array', items: { type: 'string' }, description: '`departs` that keep the scenario, `drift`' },
  },
  required: ['verdict', 'items', 'gaps', 'notes'],
}
const CHECK_SCHEMA = {
  type: 'object',
  properties: {
    result: { type: 'string', enum: ['PASS', 'FAIL', 'TIMEOUT'] },
    steps: { type: 'string', description: 'the gate round line from check.md, verbatim' },
    scanRemoved: { type: 'array', items: { type: 'string' } },
    scanAsk: { type: 'array', items: { type: 'string' }, description: 'debug / localhost / secret hits left for the person' },
    fixed: { type: 'array', items: { type: 'string' }, description: 'what was changed to turn a red step green' },
    stillRed: { type: 'array', items: { type: 'string' } },
  },
  required: ['result', 'steps', 'scanRemoved', 'scanAsk', 'fixed', 'stillRed'],
}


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
// implement-flow's verdict + lines: what /dev-implement step 3 acts on without opening the file
const finish = r => {
  const acs = (r.acs || []).map(a => `AC${a.n === 'own' ? '·own' : a.n} ${a.verdict}${a.stopReason && a.verdict !== 'PASS' ? ` — ${String(a.stopReason).slice(0, 80)}` : ''}`)
  const lines = [
    r.stage === 'red' && r.red ? `red stopped: ${(r.red.setupErrors || []).length} setup error(s) · ${(r.red.unspecced || []).length} unspecced` : '',
    acs.length ? `acs: ${acs.join(' · ')}` : '',
    r.check ? `check: ${r.check.result} · stillRed ${(r.check.stillRed || []).length}${(r.check.scanAsk || []).length ? ` · scanAsk ${r.check.scanAsk.length}` : ''}` : '',
    `proof.red: ${(r.proof.red || []).join(' ') || '—'} · proof.regression: ${(r.proof.regression || []).join(' ') || '—'}`,
    (r.outdated || []).length ? `outdated: ${r.outdated.join(' ')}` : '',
    (r.sheet || A.sheet) ? `sheet: ${(r.sheet || A.sheet).file || '—'} · answer: ${(r.sheet || A.sheet).answer || 'none in 15 min'}` : '',
    r.red && (r.red.regressionLeft || []).length ? `regressionLeft: ${r.red.regressionLeft.length}` : '',
  ]
  return shortReturn(A.ws, KEY, 'implement', r, `IMPLEMENT: ${r.stage}`, lines)
}

// ── Micro (MICRO_ROUNDS=1 — os-rebuild 5.1): a micro fix, not a round ──────────────────────────────────────
if (A.micro) {
  const M = A.micro
  if (!M.n || !Array.isArray(M.items) || M.items.length === 0 || !M.since) throw new Error('implement-flow: micro needs { n, items, since }')
  phase('Green')
  const ask = (extra) => agent(
    `${INPUTS}\n\nMICRO FIX ${M.n} (MICRO_ROUNDS=1): the review found these small defects; fix ONLY them, each at the file:line it ` +
      'names, in this worktree as it stands — no new spec, no spec edit, no refactor, no file the items do not need. A `failing-input` ' +
      'under an item is the input the fixed code must handle. Do not run fe-check: the workflow re-runs the ★ rows after you. ' +
      '`lastResult`: empty. `evidence`: one `file:line` per item.\n' + M.items.join('\n') + (extra || ''),
    { label: `micro${M.n}:implementer`, phase: 'Green', agentType: 'implementer', schema: AC_SCHEMA },
  )
  let impl = await ask('')
  if (!impl) impl = await ask('')
  const touched = readyJson(await sh(`bash ${A.ws}/.claude/scripts/check/ac-ledger.sh ${KEY} plan --touched --since ${M.since}`, `micro${M.n}:touched`, 'Check', false))
  const unitAcs = [...new Set(((touched && touched.star) || []).filter(x => x.route === 'unit').map(x => x.ac))]
  const runStars = async (tag) => {
    const res = []
    for (const n of unitAcs) {
      const r = await sh(`AC_SPECS_HEADLINE_ONLY=1 ${FE_CHECK} ac ${n}`, `micro${M.n}:${tag}:AC${n}`, 'Check', true)
      res.push({ n, pass: /RESULT: PASS/.test(r.last), last: r.last, out: r.out })
    }
    return res
  }
  let stars = impl && impl.verdict !== 'STOPPED' ? await runStars('star') : []
  const red1 = stars.filter(x => !x.pass)
  if (impl && impl.verdict !== 'STOPPED' && red1.length) {
    // one more pass with the red ★ output — then the verdict stands
    impl = (await ask(`\n\nYour first pass left these ★ unit rows red — fix the code (never the spec):\n` +
      red1.map(x => `- AC${x.n}: ${x.last}\n${x.out.slice(-8).join('\n')}`).join('\n'))) || impl
    const again = await runStars('star#2')
    stars = stars.map(x => again.find(y => y.n === x.n) || x)
  }
  const pass = Boolean(impl) && impl.verdict !== 'STOPPED' && touched !== null && stars.every(x => x.pass)
  const why = !impl ? 'the implementer returned nothing' : impl.verdict === 'STOPPED' ? `stopped — ${impl.stopReason || ''}`
    : touched === null ? 'ac-ledger --touched gave no READY' : stars.filter(x => !x.pass).map(x => `AC${x.n} ★ red`).join(' · ')
  const runtime = ((touched && touched.star) || []).filter(x => x.route !== 'unit')
  return shortReturn(A.ws, KEY, 'implement-micro',
    { stage: 'micro', n: M.n, impl, touched, stars: stars.map(({ n, pass, last }) => ({ n, pass, last })), runtimeStars: runtime },
    `IMPLEMENT: micro ${pass ? 'PASS' : 'FAIL'}`,
    [
      `micro ${M.n}: ${M.items.length} item(s) · files ${((impl && impl.files) || []).join(' ') || '—'}`,
      `touched: AC ${((touched && touched.acs) || []).join(' ') || '—'} · ★ unit ${stars.map(x => `AC${x.n} ${x.pass ? 'PASS' : 'FAIL'}`).join(' · ') || 'none'}`,
      runtime.length ? `runtime ★ for the full round: ${runtime.map(x => `AC${x.ac} ${x.route}`).join(' · ')}` : '',
      pass ? '' : `why: ${why}`,
    ])
}

// ── Red ─────────────────────────────────────────────────────────────────────
let red = null
// `🔴 red:` items (a stopped Red stage, or the review gate's «Переписати спек») go to the spec-author, never to
// an implementer — in every round type
// a review finding ON a spec (a weak assertion — its failing-input is a mutation of correct code, ISTL-7706 AC7) is the
// same kind of work: the spec-author strengthens it, it cannot run red on code that is right. A review item carries a
// `fix:`; a stop item a Green / Check run wrote (`- AC<n> · 🔴 <spec> — <failing assertion>`: the CODE is wrong) never does
const specAnchored = (f) => {
  const first = f.split('\n')[0]
  const anchor = /^- (?:AC\d+|own) · /.test(first) && /\bfix:/i.test(first) && /[\w./-]+\.(?:ts|html|scss|css|js|json)\b/.exec(first)
  // an e2e test (`e2e/`, `.claude/e2e/`, the e2e repo) is Review's verify agent's, not the unit spec-author's
  // — and the e2e repo's own paths (`tests/ISTL/UI/…`) have no `e2e` in them: a unit spec lives under `src/`
  const unit = (p) => p.endsWith('.spec.ts') && /(^|\/)src\//.test(p) && !/(^|\/)e2e(-tests)?\//.test(p)
  return Boolean(anchor && unit(anchor[0])) || /^\s*- failing-input `(?![^`]*\be2e)(?:[^`]*\/)?src\/[^`]+\.spec\.ts(:\d+)?`/m.test(f)
}
const isRedItem = (f) => /· 🔴 red:/.test(f) || specAnchored(f)
// a fix item that needs a regression test (`  - red-spec: …` · a review's `  - failing-input …` · older items: «unit spec» in
// the text): the test is the spec-author's, written BEFORE the fix, so it runs red on the code as it stands — author ≠
// implementer in a fix round too
// «unit spec» counts only as an ask («Unit spec: <what>», «add / write / with a unit spec»), never «a unit spec
// cannot see …», «Unit spec: n/a», «covered with a unit spec already»
const asksUnitSpec = (f) => /\bunit[- ]spec\s*:\s*(?!n\/?a\b|none\b|no\b|not\b|-\s*$)\S|\b(?:add|write|with|needs?|plus)\s+(?:a\s+)?(?:new\s+)?unit[- ]spec\b(?![^.\n]*\balready\b)/im.test(f)
const isRegressItem = (f) => !isRedItem(f) && (/^\s*- (red-spec:|failing-input(?![-\w]))/m.test(f) || asksUnitSpec(f))
// (a criterion without unit rows has no `ac <n>` to run its test red: its FAILED row is Review's to prove)
const regress = A.retry ? [] : A.acs.filter(a => a.units !== false && (a.fix || []).some(isRegressItem))
const redAcs = A.acs.filter(a => a.red || (a.fix || []).some(isRedItem) || regress.includes(a))
const redo = redAcs.flatMap(a => (a.fix || []).filter(isRedItem))
// in a FIX round the criterion's code already exists: a rewritten spec cannot fail against it, so its proof is
// that it fails on origin/main (spec-tamper prove-new PROVED), not `ac <n>` red
const rewrite = A.retry ? [] : redAcs.filter(a => (a.fix || []).some(isRedItem))
// the scenarios still without a test: a criterion that is only here for its regression items has none to write
const scenAcs = redAcs.filter(a => a.red || (a.fix || []).some(isRedItem))
// unit rows under no criterion (`own`: a guard, a retro's regression) need their red spec too — the suite proves them
// every unit row still without a test, by name — a criterion's too: a bare `red` flag let the spec-author skip one (L-041)
const missingOf = p => (A.missing || A.own || []).filter(l => l.startsWith(p))
const ownRed = missingOf('own\t')
// a fix round freezes by `accept` even when nothing was frozen yet: `snapshot` would freeze every changed spec, and an
// existing main spec an earlier round edited would lose its diff against origin/main
const isFixRound = !A.retry && A.acs.some(a => (a.fix || []).length > 0)
const freezeByAccept = A.frozen || isFixRound
// EPOCHS: the round's epochs open before Red, so `fe-check ac <n>` judges the ★ unit rows only from here (epoch.sh begin)
if (EPOCHS && !readyJson(await sh(`${EPOCH} begin --acs "${A.acs.map(a => a.n).join(' ')}"`, 'epoch:begin', 'Red', false))) {
  throw new Error('implement-flow: epoch.sh begin gave no READY')
}
phase('Red')
if (redAcs.length === 0 && ownRed.length === 0) {
  log('Red skipped — this round has no unit scenario without a test and no fix item asking for one')
} else {
  red = await agent(
    `${INPUTS}\n\n` +
      (scenAcs.length > 0 || ownRed.length > 0
        ? `Write the FAILING specs for the \`unit\`-routed scenarios of ${[...scenAcs.map(a => `AC${a.n}`), ...(ownRed.length > 0 ? ['the `own` rows (no criterion)'] : [])].join(', ')} ` +
          'that have no test yet — no spec file, or a spec file with no block naming the scenario — and nothing ' +
          'else: no feature code, no change to an existing test. ' +
          (scenAcs.some(a => missingOf(`AC${a.n}\t`).length) ? `Every line below is yours — write each file / block:\n` +
            `${scenAcs.flatMap(a => missingOf(`AC${a.n}\t`)).join('\n')}\n` : '')
        :'No scenario of this round is without a test — your work is the regression tests below, nothing else. ') +
      (regress.length > 0
        ? `\n\nREGRESSION tests of a FIX round — the implementer fixes the code AFTER you, so the code as it stands still has ` +
          'each bug and every test you add here must FAIL now, on an assertion — and `fe-check ac <n>` must record that red on this ' +
          'code plus your test files only (`red-proof.sh --regression` accepts no other run: an edit to any existing non-test ' +
          'file voids it; a NEW compile-only stub file does not). A test an earlier attempt of this round already wrote (its ' +
          '`specs.red.md` round, the spec file) is not written twice — leave it, say so in specs.red.md. Write exactly the tests these items ask for ' +
          '(their `red-spec:` line, or the «unit spec» the item names; a `failing-input` line → a test that drives exactly that input ' +
          'with the same event shape — typed key by key, a blur, a drag) — never the fix itself, never a change to an existing ' +
          'assertion. EVERY test you add must run red: a positive control you add on purpose (green on the old code by ' +
          'design) is named by its `it` title on a line with «guard» in your specs.red.md round, or it fails the proof. ' +
          'Add them to the spec files the spec map gives the item\'s criterion, inside the `describe(\'Scenario: …\')` ' +
          'block whose behavior they pin (a nested `describe(\'When …\')` is fine), so `fe-check ac <n>` runs them. Drive the bug ' +
          'through the public surface that exists today; a test that cannot compile before the fix (it needs an API only the ' +
          'fix adds) goes in `regressionLeft` with why — never a stub over existing code, never `unspecced` (it does not stop the ' +
          'flow: Review settles it, rules/flow-phase-report.md § 3):\n' +
          `${regress.flatMap(a => (a.fix || []).filter(isRegressItem)).join('\n')}\n`
        : '') +
      'Wrap each scenario in ' +
      "`describe('Scenario: <title verbatim>')` so `fe-check ac <n>` finds it. Each must fail for the RIGHT " +
      'reason — an assertion or a missing implementation, never a compile / import / setup error: the build ' +
      'type-checks every spec, so a symbol the plan creates that does not exist yet gets a compile-only stub ' +
      '(the planned signature, body `throw new Error(\'not implemented\')`), named in specs.red.md. When every ' +
      `file is written, run them once: \`${FE_CHECK} test <spec.ts>…\`; fix and re-run only a file that ` +
      `errored on setup. Prove them red: \`${FE_CHECK} ac <n>\` once for each of ${redAcs.filter(a => !rewrite.includes(a) || regress.includes(a)).map(a => `AC${a.n}`).join(', ') || '(none)'} — every ` +
      'one must print FAIL on an assertion or a stub that throws, unless every new spec of that criterion is a guard of ' +
      'behavior main already has (`AC<n> · own`: green is right) (it is recorded in ac-runs.md; a PASS means the specs ' +
      'prove nothing — fix them and prove again; `could not build` or a runner that could not build is a `setupErrors` entry). ' +
      (rewrite.length > 0 ? `For the rewritten specs of ${rewrite.map(a => `AC${a.n}`).join(', ')} the code already exists, so ` +
        `instead of \`ac <n>\` run them on origin/main — BEFORE freezing: \`bash ${A.ws}/.claude/scripts/check/spec-tamper.sh ` +
        `${KEY} prove-new\` (it takes every spec that differs from its reference, an added \`it\` included). Return its line for ` +
        'each rewritten file verbatim in `prove` («🟢 red on an assertion without the feature: <file>» / «🟠 passes without the ' +
        'feature: <file>» / «🟠 red only because it does not compile …: <file>», with its «red scenarios on origin/main» line), ' +
        'and after the freeze `accept`\'s «<file> vs its frozen copy: …» line; «🟠 passes without the feature» → sharpen the ' +
        'spec once and run it again. Review settles them (dev-review step 4). ' : '') +
      `ONLY THEN freeze the final text: ${freezeByAccept
        ? `\`bash ${A.ws}/.claude/scripts/check/spec-tamper.sh ${KEY} accept <the spec files you wrote or changed, worktree-relative: src/…spec.ts>\` (${A.frozen ? 'the set is already frozen' : 'a fix round'} — never \`snapshot\`; no spec changed → skip it, \`files\` empty)`
        : `\`bash ${A.ws}/.claude/scripts/check/spec-tamper.sh ${KEY} snapshot${(A.outdated || []).map(p => ` --except ${p}`).join('')}\``}, and ` +
      `append your account (files, per scenario red/green and why) to ${WORK}/specs.red.md as \`## round <n> · <ISO>\`. ` +
      'A scenario that resists a sound unit spec is reported in `unspecced`, never forced. ' +
      (ownRed.length > 0 ? `\n\nThe \`own\` rows without a test (no \`ac\` key — \`fe-check test <spec.ts>\` runs them). A guard of ` +
        'behavior that already works on main (an `own` row, or an `AC<n> · own` row under a criterion) is a CHARACTERIZATION spec: green from the start is right, never fake a red ' +
        `(count it in \`green\`, say «guard» in specs.red.md); a guard of NEW behavior is red like the rest:\n${ownRed.join('\n')}\n` : '') +
      (redo.length > 0 ? `\n\n${A.retry ? 'An earlier Red stage stopped on these' : 'The review gate asked to rewrite these specs'} — ` +
        `fix them first (the specs this ticket wrote may change; a test from main only gains assertions, never loses one). ` +
        'An item anchored on a spec is a review finding that the spec is weak: its `failing-input` is a mutation of code that ' +
        'is right — strengthen the spec until that mutation would turn it red; it stays green on the code as it stands:\n' +
        `${redo.join('\n')}\n` +
        '' : '') +
      (EPOCHS ? '\n\nEPOCHS=1 (rationale/epochs.md): write RED specs ONLY for the ★ unit rows — a spec-map row whose Route cell ' +
        'starts with `★` — of the criteria above; every other unit row (a line above for a non-★ row included) is written AFTER ' +
        'Green by a later spec-author on the finished code, never now. `fe-check ac <n>` judges only the ★ rows while the epochs ' +
        'run; a criterion whose ★ is not a unit row has nothing to write now (its `ac` prints 🟤 — that is right). ' : '') +
      `${ONE_CALL}`,
    { label: 'red:spec-author', phase: 'Red', agentType: 'spec-author', schema: RED_SCHEMA },
  )
  if (!red) throw new Error('implement-flow: the spec-author returned nothing')
  // spec-tamper's snapshot lints the frozen set (skip / only, typing sent as one event): the frozen copy is
  // the reference every later check compares with, so a hit there is never caught again — stop here
  const lint = /lint: ([1-9]\d*)/.exec(red.snapshot || '')   // SNAPSHOT: or ACCEPTED: — both lint
  // no freeze line = nothing frozen (an `ERROR:` — e.g. an --except naming no changed spec): Green must not run on it
  // (a frozen set the round did not touch has nothing to accept — `files` empty is no freeze failure)
  if (!/^(SNAPSHOT|ACCEPTED):/.test((red.snapshot || '').trim()) && !(freezeByAccept && (red.files || []).length === 0)) red.setupErrors.push(`the specs were not frozen: ${red.snapshot || 'no snapshot line'}`)
  // a rewrite that is not PROVED on origin/main proves nothing — the review gate would loop on it
  // the rewrite's prove-new lines (red.prove) are evidence for the review gate, never a stop here: a file-level
  // verdict cannot say which scenario went red, and a hard stop looped the fix round
  if (red.setupErrors.length > 0 || red.unspecced.length > 0 || lint) {
    log(`Red stopped: ${red.setupErrors.length} setup error(s), ${red.unspecced.length} unspecced scenario(s)${lint ? `, snapshot lint ${lint[1]}` : ''}`)
    return await finish({ stage: 'red', red, acs: [], check: null, proof: proofOf() })
  }
}
// which criteria /dev-implement step 3 hands to red-proof.sh, and how: a regression criterion of a fix round is proven
// file-level (`--regression`: red on the round's base tree + test files only), the rest by their own new scenarios — a
// criterion can be in both lists; a rewrite's specs are proven by prove-new instead (`red.prove`)
function proofOf() {
  return {
    red: scenAcs.filter(a => !rewrite.includes(a)).map(a => a.n),
    regression: regress.map(a => a.n),
  }
}

// existing specs a planned change or a fix item outdates — rewritten in-flow by the spec-author (L-052)
const specOf = s => (/[\w./-]+\.spec\.ts/.exec(s) || [s.split(/\s/)[0]])[0]
let outdated = []
const rewriteOutdated = (specs, stage, failing) => agent(`${INPUTS}\n\nRewrite these existing specs to the new behavior the plan ` +
  `(its latest ### Amendments line first) or this round's fix items name: ${specs.join(', ')}. They failed with:\n${failing}\n` +
  `Run each with \`${FE_CHECK} test <spec>\` until it is green. ` +
  'Do NOT run spec-tamper snapshot/accept; append nothing to specs.red.md. Return the files.',
  { label: 'outdated:spec-author', phase: stage, agentType: 'spec-author', schema: RED_SCHEMA })
// the plan's basenames (Scope/Steps + MODIFIED/REMOVED Targets) and every Target `*.spec.ts` of the spec map — one
// scout, read once, only when a stop needs it
let mapMemo = null
const mapOf = async () => mapMemo || (mapMemo = await (async () => {
  const m = (await agent(
    `Read ${WORK}/plan.md and ${WORK}/scenarios.md. Return the BASENAMES (e.g. \`a.component.ts\`) of every file ` +
      'named in plan.md `### Scope` and `### Steps` (all its `####` groups), plus every file in the Target cell of a ' +
      'spec-map row whose Requirement is marked MODIFIED or REMOVED; and in `specs` every `*.spec.ts` path in the ' +
      'Target cell of ANY spec-map row. Nothing else; no judgement.',
    { label: 'outdated:planned', phase: 'Check', agentType: 'scout', effort: 'low',
      schema: { type: 'object', properties: { basenames: { type: 'array', items: { type: 'string' } },
        specs: { type: 'array', items: { type: 'string' } } }, required: ['basenames', 'specs'] } },
  )) || {}
  return { basenames: m.basenames || [], specs: m.specs || [] }
})())

// ── Green — one fresh implementer per criterion, in order ───────────────────
const done = []
if (!EPOCHS) {
phase('Green')
for (const [i, ac] of GREEN_ORDER.entries()) {
  if (SLICES && (i === 0 || SLICE_OF.get(GREEN_ORDER[i - 1].n) !== SLICE_OF.get(ac.n))) {
    const si = SLICE_OF.get(ac.n)
    log(`Slice ${si === undefined ? '(поза зрізами)' : SLICES[si].name}: AC${GREEN_ORDER.filter(x => SLICE_OF.get(x.n) === si).map(x => x.n).join(', AC')}`)
  }
  const sliceStart = SLICES && i > 0 && SLICE_OF.get(GREEN_ORDER[i - 1].n) !== SLICE_OF.get(ac.n)
  const items = (ac.fix || []).filter(f => !isRedItem(f))
  if (items.length === 0 && rewrite.includes(ac)) items.push(`- AC${ac.n} · its specs were rewritten by the spec-author: run \`ac ${ac.n}\`; change code only where it is red`)
  const isFix = items.length > 0 && !A.retry
  const scope = isFix
    ? `This is a FIX round. Your scope is exactly these items, in this order — change nothing they do not name:\n${items.join('\n')}\n` +
      'An item with a `failing-input` or `repro:` line is fixed only when that input / repro is clean on every route it names (repro: run it through ' +
      `\`playwright-cli -s=${KEY}-fix\`${A.serve ? ` against ${A.serve}, logged in first: \`goto ${A.serve}/auth/login\` → \`state-load\` the newest ` +
      `${A.ws}/.claude/browser/.state/localhost-${(A.serve.match(/:(\d+)/) || [])[1]}/*.json → \`goto\` the route, never \`open\`` : ''}; paste the output, ` +
      'close the session; no login → say so). For an item that adds state (a flag, listener, ' +
      'effect, retry, cache) list where it is set and cleared on success, error, cancel, destroy and re-entry, and handle each. ' +
      (regress.includes(ac) ? 'The regression tests these items ask for were written by the spec-author before you and are red on ' +
        `the code as it stands (${WORK}/specs.red.md, its last round): turn them green — never write them again. ` : '') +
      'Never add, edit or delete a `*.spec.ts` in a fix round: its tests are the spec-author\'s; a test you think is missing goes in `notes`.'
    : `Implement the plan's \`#### AC${ac.n}\` group${i === 0 && A.foundation ? ' — and `#### Foundation` first (what an earlier attempt left of it), it comes before AC' + ac.n : ''}` +
      `, plus every \`### Amendments\` line that names one of its steps — an amendment overrides the step it names (L-090). ` +
      (done.length > 0 ? `AC${done.map(d => d.n).join(', AC')} are already green — keep them green.` : '') +
      (sliceStart ? ` A new slice starts with you: first run \`ac\` on AC${done.map(d => d.n).join(', AC')} once, so the slice before is whole.` : '') +
      (items.length > 0 ? `\nAn earlier attempt stopped here — cover these too:\n${items.join('\n')}` : '')
  const run = (extra) => agent(
    `${INPUTS}\n\nYou own ONE criterion: AC${ac.n} «${ac.title}».\n${scope}\n\n` +
      (ac.units === false
        ? `AC${ac.n} has NO unit rows: \`${FE_CHECK} ac ${ac.n}\` prints 🟤 and proves nothing — Review proves it in the ` +
          'browser. Done = every step of its group built — by you or by an earlier attempt (verdict PASS with the group\'s ' +
          `changed files in \`files\` — \`git -C ${TREE} status --porcelain\` and \`git -C ${TREE} diff --name-only origin/main...\` ` +
          'show what an earlier attempt built; a step that leaves no code — a command, a recorded answer — is done by its ' +
          'command and output in `evidence`; nothing built and no evidence → FAIL). ' +
          'Run `ac` on the criteria before it once at the end, so nothing earlier went red. '
        : `Write the minimum code to turn AC${ac.n}'s red specs green` +
          (isFix ? '. ' : ', then the refactor checkpoint on the code this ticket wrote, while green. ') +
          `Your check: \`${FE_CHECK} ac ${ac.n}\` — iterate until it prints PASS; it also names an earlier criterion that ` +
          'went red (fix that first). ') +
      `\`test <spec.ts>\` only for an \`own ·\` item's spec${isFix ? '' : ' or a spec file you added'}; never ` +
      '`tsc`, `lint`, `fix`, `suite`, `build` or `gate` — the flow runs them once at the end. ' +
      `${ONE_CALL} Never edit, delete, .skip or relax a spec assertion: a red spec that is itself wrong → ` +
      'verdict STOPPED with why. A change the plan never named is drift: do not make it, put it in `notes`.' + (extra || ''),
    { label: `green:AC${ac.n}`, phase: 'Green', agentType: 'implementer', schema: AC_SCHEMA },
  )
  // a criterion without unit rows has no script verdict: a PASS that changed no file and shows no evidence built
  // nothing. A step that leaves no code (a command whose result is «nothing changed», a recorded answer — ISTL-7711
  // AC2 stopped three times on this) passes on its `evidence`, and the critic below reads that evidence
  const judge = (x) => (x && x.verdict === 'PASS' && ac.units === false && (!x.files || x.files.length === 0) &&
    (!x.evidence || x.evidence.length === 0)
    ? { ...x, verdict: 'FAIL', stopReason: 'no unit rows, no file changed and no evidence — nothing was built' } : x)
  let r = judge(await run())
  if (r && r.verdict === 'FAIL') {
    log(`AC${ac.n} still red — one fresh attempt`)
    r = judge(await run(`\n\nA previous attempt stopped red: ${r.lastResult} — ${r.stopReason}. Start from the code as it stands.`))
  }
  // a stop on a spec the ticket's spec map owns, or whose source a fix item anchors, is outdated (L-052 · L-092 · L-107 · L-112)
  const base = p => p.slice(p.lastIndexOf('/') + 1).replace(/\.spec\.ts$/, '.ts')
  const said = r ? `${r.stopReason || ''} ${r.lastResult || ''}` : ''
  const named = !r || r.verdict === 'PASS' ? [] : [...new Set(said.match(/[\w./-]+\.spec\.ts/g) || [])]
  const owned = named.length > 0 ? (await mapOf()).specs : []
  const stale = named.filter(sp => owned.some(p => p.endsWith(sp.slice(sp.lastIndexOf('/') + 1))) || (isFix && items.some(f => f.includes(base(sp)))))
  if (stale.length > 0) {
    log(`AC${ac.n}: outdated specs: ${stale.join(', ')} — rewritten in-flow`)
    const w = await rewriteOutdated(stale, 'Green', said)
    if (!w || w.red > 0) return await finish({ stage: 'green', red, acs: [...done, { n: ac.n, verdict: 'STOPPED', stopReason: `outdated rewrite left red: ${stale.join(', ')}` }], check: null, outdated, proof: proofOf() })
    outdated.push(...stale)
    r = judge(await run(`\n\nThe outdated spec(s) ${stale.join(', ')} were rewritten to the new contract. Start from the code as it stands.`))
  }
  if (!r || r.verdict !== 'PASS') {
    log(`AC${ac.n}: ${r ? r.verdict : 'no answer'} — the flow stops here`)
    return await finish({ stage: 'green', red, acs: [...done, { n: ac.n, ...(r || { verdict: 'STOPPED', stopReason: 'the agent returned nothing' }) }], check: null, outdated, proof: proofOf() })
  }
  // the specs are green; whether every step is built, and every claim backed, is the critic's — writer ≠ certifier
  // (rationale/impl-critic.md). Gaps → one revise implementer, one re-check; still gaps → the person's call
  const critique = (x) => agent(
    `Ticket ${KEY}. Worktree: ${TREE}. Work dir: ${WORK}. Criterion AC${ac.n} «${ac.title}».\n` +
      `Its scope:\n${isFix ? items.join('\n') : `the plan's \`#### AC${ac.n}\` group${i === 0 && A.foundation ? ' and `#### Foundation`' : ''} in ${WORK}/plan.md, plus every ` +
        '`### Amendments` line that names one of its steps — an amendment overrides the step it names (L-090)' +
        (items.length > 0 ? `, plus these items of an earlier attempt:\n${items.join('\n')}` : '')}\n` +
      `${ac.units === false ? `AC${ac.n} has NO unit rows — nothing but you judges it before Review.` : `\`fe-check ac ${ac.n}\` PASS: ${x.lastResult}`}\n` +
      `The implementer's answer:\n${JSON.stringify({ files: x.files, fixed: x.fixed, evidence: x.evidence, notes: x.notes }, null, 2)}`,
    { label: `critic:AC${ac.n}`, phase: 'Critic', agentType: 'impl-critic', schema: CRITIC_SCHEMA },
  )
  const gapsOf = (c) => (c && c.verdict === 'GAPS' ? c.gaps : [])
  const gapLines = (g) => g.map(x => `- AC${ac.n} · 🔴 ${x.kind} \`${x.where}\` — ${x.item}: ${x.what} — done: ${x.done}`).join('\n')
  // a dead critic is retried once: for a criterion without unit rows it is the only reader of the evidence
  let c = (await critique(r)) || (await critique(r))
  // a repro the answer never drove is a gap, not the critic's judgment (rationale/impl-critic.md L-047)
  const reproN = isFix ? items.filter(s => /\n\s*- repro:/.test(s)).length : 0
  if (reproN > 0 && !/playwright-cli/.test(JSON.stringify(r.evidence || []))) {
    const g = { kind: 'unproven', where: 'evidence', item: `${reproN} repro item(s)`, what: 'no playwright-cli output in evidence', done: 'the repro driven and its output pasted' }
    c = c && c.verdict === 'GAPS' ? { ...c, gaps: [...c.gaps, g] } : { ...(c || { items: [], notes: [] }), verdict: 'GAPS', gaps: [g] }
  }
  if (gapsOf(c).length > 0) {
    log(`AC${ac.n}: critic found ${gapsOf(c).length} gap(s) — one revise`)
    const fixR = judge(await run(`\n\nYour criterion already passed its specs; an independent critic found these gaps — close each ` +
      `(build what is missing, or produce the evidence it names), keep \`ac ${ac.n}\` green:\n${gapLines(gapsOf(c))}`))
    if (fixR && fixR.verdict === 'PASS') {
      // the revise answered for its gaps only: the first answer's evidence, fixes and notes still stand
      const cat = (k) => [...new Set([...(r[k] || []), ...(fixR[k] || [])])]
      r = { ...fixR, files: cat('files'), evidence: cat('evidence'), fixed: cat('fixed'), notes: cat('notes') }
      c = await critique(r)
    }
    if (!fixR || fixR.verdict !== 'PASS' || gapsOf(c).length > 0) {
      log(`AC${ac.n}: critic gaps left — the flow stops here`)
      const left = gapsOf(c)
      // r is the merged answer after a PASS revise; a FAIL revise is merged here so the first answer's files stay
      const cat = (k) => [...new Set([...(r[k] || []), ...((fixR && fixR[k]) || [])])]
      const last = fixR && fixR.verdict === 'PASS' ? r : { ...(fixR || r), files: cat('files'), evidence: cat('evidence'), fixed: cat('fixed'), notes: cat('notes') }
      return { stage: 'green', red, acs: [...done, { n: ac.n, ...last, verdict: 'STOPPED', critic: c,
        stopReason: `critic: ${left.length} gap(s) after one revise${fixR && fixR.verdict !== 'PASS' ? ` (the revise ended ${fixR.verdict}: ${fixR.stopReason})` : ''}\n${gapLines(left)}` }], check: null, outdated, proof: proofOf() }
    }
  }
  // a dead critic is a coverage gap, not a clean result — the review gate shows it
  if (!c) log(`AC${ac.n}: the critic returned nothing — unchecked`)
  done.push({ n: ac.n, ...r, critic: c || { verdict: 'UNCHECKED', items: [], gaps: [], notes: ['the critic returned nothing'] } })
}
}

// ── Epochs (EPOCHS=1 — os-rebuild step 4; built exactly on rationale/epochs.md) ─────────────────
// A frozen base, one tree per criterion, each patch checked ALONE on the base (lib/epoch.sh verify), the best
// non-conflicting set merged, the rest corrected and searched again. The old Green loop above is the path while
// EPOCHS is unset; both stay for two weeks after an S-lane and a medium ticket pass here (os-rebuild § Крок 4).
if (EPOCHS) {
  phase('Epochs')
  const PAR = Math.max(1, Math.min(3, Number(A.epochPar) || 2))   // 2–3 trees an epoch, under res-guard's tree cap
  const MAX_EPOCHS = 8
  const st = readyJson(await sh(`${EPOCH} status`, 'epoch:status', 'Epochs', false)) || {}
  // a restarted workflow goes on from the last finished epoch: what was merged stays merged (epochs.md)
  const inBase = new Set(String(st.merged || '').split(/\s+/).filter(Boolean).map(a => Number(a.replace(/^AC/, ''))))
  const zero = new Map(Object.entries(st.zero || {}).map(([k, v]) => [Number(k.replace(/^AC/, '')), Number(v)]))
  const corr = new Map()      // n → the verified correction for its next epoch (R̂_b): red specs, the conflicting file
  const answers = new Map()   // n → its implementer's last answer (files · evidence · notes) — the critic reads it
  const stopped = []
  // epoch 0 — Foundation, one block, by one implementer on the base itself
  if (!st.base) {
    if (A.foundation) {
      const f = await agent(
        `${INPUTS}\n\nEpoch 0 (EPOCHS=1): implement ONLY the plan's \`#### Foundation\` group, plus every \`### Amendments\` ` +
          'line that names one of its steps — no criterion\'s group (each criterion gets its own tree after you). ' +
          `Run \`${FE_CHECK} test <spec.ts>\` only for a spec the Foundation group names; never tsc / lint / suite / build. ` +
          `${ONE_CALL} Never edit, delete, .skip or relax a spec assertion. Verdict PASS when every Foundation step is built.`,
        { label: 'epoch0:foundation', phase: 'Epochs', agentType: 'implementer', schema: AC_SCHEMA },
      )
      if (!f || f.verdict !== 'PASS') {
        return await finish({ stage: 'green', red, acs: [{ n: 'own', ...(f || {}), verdict: 'STOPPED', stopReason: `Foundation (epoch 0): ${f ? f.stopReason : 'the agent returned nothing'}` }], check: null, outdated, proof: proofOf() })
      }
      answers.set('foundation', f)
    }
    const b = readyJson(await sh(`${EPOCH} base`, 'epoch0:base', 'Epochs', false))
    if (!b) return await finish({ stage: 'green', red, acs: [{ n: 'own', verdict: 'STOPPED', stopReason: 'epoch.sh base gave no READY — the base was not committed' }], check: null, outdated, proof: proofOf() })
  }
  const searchOne = async (ac, e) => {
    const t = await sh(`${EPOCH} tree AC${ac.n}`, `epoch${e}:tree:AC${ac.n}`, 'Epochs', false)
    const tj = readyJson(t)
    if (!tj) return { ac, wait: t.last }
    const items = (ac.fix || []).filter(f => !isRedItem(f))
    const isFix = items.length > 0 && !A.retry
    const prompt =
      `Ticket ${KEY}. Your tree (write code here ONLY): ${tj.tree} — an EPOCH tree of the base (rationale/epochs.md); the ` +
      `ticket's worktree ${TREE} is the base and is never written by you. Read ${WORK}/plan.md (its \`## Brief\` first) and ` +
      `${WORK}/scenarios.md; the user's standing decisions: the \`user-context\` section of ${WORK}/research.md.\n\n` +
      `You own ONE criterion: AC${ac.n} «${ac.title}». ` +
      (isFix ? `This is a FIX round — your scope is exactly these items:\n${items.join('\n')}\n`
        : `Implement the plan's \`#### AC${ac.n}\` group plus every \`### Amendments\` line that names one of its steps. `) +
      (ac.units === false
        ? `AC${ac.n} has NO unit rows: build its group; \`ac\` proves nothing — done = its files changed and every step in \`evidence\`. `
        : `Your check: \`${FE_CHECK} --tree AC${ac.n} ac ${ac.n}\` — at most THREE calls in this epoch (H = 3); it judges the ★ unit ` +
          'rows while the epochs run. Then return as the tree stands: PASS, or FAIL with what is left in `stopReason` — the ' +
          'flow checks your patch alone on the base and merges it when it gains rows without breaking any. ') +
      (corr.has(ac.n) ? `\n\nThe check of your previous epoch (verified, not an opinion) — start from it:\n${corr.get(ac.n)}\n` : '') +
      `\`test <spec.ts>\` only for a spec file you added; never tsc / lint / suite / build / gate. ${ONE_CALL} Never edit, ` +
      'delete, .skip or relax a spec assertion: a red spec that is itself wrong → STOPPED with why. A change the plan never ' +
      'named is drift: do not make it, put it in `notes`.'
    let r = await agent(prompt, { label: `epoch${e}:AC${ac.n}`, phase: 'Epochs', agentType: 'implementer', schema: AC_SCHEMA })
    // an invalid answer costs no search step: the same prompt once more (rationale/epochs.md § not carried over)
    if (!r) r = await agent(prompt, { label: `epoch${e}:AC${ac.n} #2`, phase: 'Epochs', agentType: 'implementer', schema: AC_SCHEMA })
    if (!r) return { ac, r: null, why: 'the implementer returned nothing twice' }
    if (r.verdict === 'STOPPED') return { ac, r, stop: r.stopReason || 'STOPPED without a reason' }
    const p = readyJson(await sh(`${EPOCH} patch AC${ac.n}`, `epoch${e}:patch:AC${ac.n}`, 'Epochs', false))
    const vr = await sh(`${EPOCH} verify AC${ac.n}`, `epoch${e}:verify:AC${ac.n}`, 'Epochs', true)
    return { ac, r, p, v: readyJson(vr), vlast: vr.last }
  }
  let e = Number(st.epoch) || 0
  for (;;) {
    const pending = GREEN_ORDER.filter(a => !inBase.has(a.n) && !stopped.some(s => s.n === a.n))
    if (pending.length === 0) break
    if (e >= MAX_EPOCHS) {
      for (const a of pending) stopped.push({ n: a.n, ...(answers.get(a.n) || {}), verdict: 'STOPPED', stopReason: `epochs: ${MAX_EPOCHS} epochs used and AC${a.n} is not in the base — ${corr.get(a.n) || 'no verified gain'}` })
      break
    }
    e += 1
    // a slice is finished before the next one starts (os-rebuild 2.8: epochs run inside a slice)
    const si = SLICES ? SLICE_OF.get(pending[0].n) : undefined
    const batch = (SLICES ? pending.filter(a => SLICE_OF.get(a.n) === si) : pending).slice(0, PAR)
    log(`Epoch ${e}: AC${batch.map(a => a.n).join(', AC')}`)
    const res = await Promise.all(batch.map(a => searchOne(a, e)))
    if (res.every(x => x.wait)) {
      return await finish({ stage: 'green', red, acs: [...done, ...batch.map(x => ({ n: x.n, verdict: 'STOPPED', stopReason: `epochs: no tree could start — ${res[0].wait}` }))], check: null, outdated, proof: proofOf() })
    }
    for (const x of res) {
      if (x.r) answers.set(x.ac.n, x.r)
      if (x.stop) stopped.push({ n: x.ac.n, ...x.r, verdict: 'STOPPED', stopReason: x.stop })
      else if (x.why) stopped.push({ n: x.ac.n, verdict: 'STOPPED', stopReason: x.why })
    }
    const ok = res.filter(x => x.v && !x.stop)
    const candidates = ok.filter(x => x.v.already || (x.v.gain > 0 && (x.v.regress || []).length === 0)).map(x => x.ac.n)
    let merged = [], deferred = {}
    if (candidates.length > 0) {
      const m = readyJson(await sh(`${EPOCH} merge ${candidates.map(n => `AC${n}`).join(' ')}`, `epoch${e}:merge`, 'Epochs', false))
      if (!m) return await finish({ stage: 'green', red, acs: [...done, ...stopped, { n: batch[0].n, verdict: 'STOPPED', stopReason: 'epoch.sh merge gave no READY — the base is as the last epoch left it' }], check: null, outdated, proof: proofOf() })
      merged = m.merged || []; deferred = m.deferred || {}
      if (merged.length > 0) {
        const c = readyJson(await sh(`${EPOCH} confirm`, `epoch${e}:confirm`, 'Epochs', true))
        if (!c) return await finish({ stage: 'green', red, acs: [...done, ...stopped, { n: merged[0], verdict: 'STOPPED', stopReason: 'epoch.sh confirm gave no READY' }], check: null, outdated, proof: proofOf() })
        for (const [k, why] of Object.entries(c.undone || {})) { const n = Number(k.replace(/^AC/, '')); merged = merged.filter(x => x !== n); corr.set(n, String(why)) }
        const nowIn = new Set(String(c.merged || '').split(/\s+/).filter(Boolean).map(a => Number(a.replace(/^AC/, ''))))
        merged = merged.filter(n => nowIn.has(n))
      }
      for (const x of ok) if (x.v.already) merged.push(x.ac.n)
    }
    for (const x of ok) {
      const n = x.ac.n
      if (merged.includes(n)) {
        // in the base: done when its rows are all green (or it has none); a partial gain searches on from the new base
        if (x.v.already || x.v.pass) {
          inBase.add(n); zero.set(n, 0)
          done.push({ n, ...x.r, verdict: 'PASS', lastResult: `epoch ${e}: in the base — gain ${x.v.gain}, ${x.v.before} → ${x.v.after} red row(s)` })
          await sh(`${EPOCH} drop AC${n}`, `epoch${e}:drop:AC${n}`, 'Epochs', false)
        } else {
          zero.set(n, 0); corr.set(n, `Your patch is in the base (gain ${x.v.gain}); still red: ${(x.v.reasons || []).join(' · ')}`)
          await sh(`${EPOCH} drop AC${n}`, `epoch${e}:drop:AC${n}`, 'Epochs', false)
        }
        continue
      }
      if (deferred[`AC${n}`]) {
        // a gain that did not fit with the best colour: rebased onto the new base, tried again next epoch
        const rb = readyJson(await sh(`${EPOCH} rebase AC${n}`, `epoch${e}:rebase:AC${n}`, 'Epochs', false))
        corr.set(n, `Your patch was green alone (gain ${x.v.gain}) but ${deferred[`AC${n}`]}, which went into the base first. ` +
          (rb && !rb.clean ? `Your tree is on the new base with conflict markers in: ${(rb.conflicts || []).join(', ')} — resolve them keeping both changes.` : 'Your tree was rebased onto the new base cleanly — check it is still whole.'))
        continue
      }
      const z = (zero.get(n) || 0) + 1
      zero.set(n, z)
      corr.set(n, (x.v.reasons || []).join('\n') || `no gain: ${x.vlast}`)
      if (merged.length > 0) await sh(`${EPOCH} rebase AC${n}`, `epoch${e}:rebase:AC${n}`, 'Epochs', false)
      // patience: two epochs in a row without a gain → the person's call
      if (z >= 2) stopped.push({ n, ...x.r, verdict: 'STOPPED', stopReason: `epochs: no gain two epochs in a row — ${corr.get(n)}` })
    }
    for (const x of res) {
      if (x.r && !x.v && !x.stop && !x.why) {
        const z = (zero.get(x.ac.n) || 0) + 1; zero.set(x.ac.n, z); corr.set(x.ac.n, `the check of your patch gave no verdict: ${x.vlast}`)
        if (z >= 2) stopped.push({ n: x.ac.n, ...x.r, verdict: 'STOPPED', stopReason: `epochs: no verdict two epochs in a row — ${x.vlast}` })
      }
    }
  }
  if (stopped.length > 0) {
    log(`Epochs stopped: AC${stopped.map(s => s.n).join(', AC')} — the base keeps its wip(epoch) commits; a retry goes on from it`)
    return await finish({ stage: 'green', red, acs: [...done, ...stopped], check: null, outdated, proof: proofOf() })
  }
  // resumed criteria merged by an earlier run carry no answer here: the critic reads the plan and the tree alone
  for (const n of inBase) if (!done.some(d => d.n === n)) done.push({ n, verdict: 'PASS', lastResult: 'in the base (an earlier run of this round)', files: [], fixed: [], evidence: [], notes: [], stopReason: '' })
  const sq = readyJson(await sh(`${EPOCH} squash`, 'epochs:squash', 'Epochs', false))
  if (!sq || !sq.squashed) return await finish({ stage: 'green', red, acs: [...done, { n: done[0] ? done[0].n : 'own', verdict: 'STOPPED', stopReason: `epoch.sh squash: ${sq ? sq.why : 'no READY'}` }], check: null, outdated, proof: proofOf() })

  // ── After-green — the non-★ unit rows, written on the finished code by the spec-author (os-rebuild 4.8) ──
  const later = (A.missing || A.own || []).filter(l => /^AC\d+\t/.test(l))
  if (later.length > 0) {
    phase('After-green')
    const ag = await agent(
      `${INPUTS}\n\nAFTER-GREEN specs (EPOCHS=1, rules/flow-tdd-bdd.md § The loop): every criterion is built and its ★ specs are ` +
        'green. Write the specs of the OTHER unit rows of the spec map — the lines below that still have no test (a ★ row ' +
        'the Red stage already wrote is done: skip it) — on the code as it stands, inside `describe(\'Scenario: <title verbatim>\')`, ' +
        'never a change to an existing assertion, never feature code:\n' + `${later.join('\n')}\n` +
        `Run them once: \`${FE_CHECK} test <spec.ts>…\` — they must be GREEN on this code (a red one: the code or your spec is ` +
        'wrong — fix the spec only when it misreads the scenario; otherwise list it in `setupErrors` with the failing assertion). ' +
        `Then prove each on origin/main: \`bash ${A.ws}/.claude/scripts/check/spec-tamper.sh ${KEY} prove-new --after-green\` — red ` +
        'there = PROVED; «🟠 passes without the feature» = PROVES-NOTHING: sharpen that test once and prove again. Return its lines ' +
        `verbatim in \`prove\`. Freeze: \`bash ${A.ws}/.claude/scripts/check/spec-tamper.sh ${KEY} accept <your files>\`. Append to ` +
        `${WORK}/specs.red.md a block \`## after-green · <ISO>\`: each file, its scenarios, and the prove-new line (PROVED / ` +
        `PROVES-NOTHING). Finally \`${FE_CHECK} ac <n>\` once for each of AC${A.acs.map(a => a.n).join(', AC')} — every one must ` +
        `print PASS (now on all its unit rows). ${ONE_CALL}`,
      { label: 'after-green:spec-author', phase: 'After-green', agentType: 'spec-author', schema: RED_SCHEMA },
    )
    if (!ag || (ag.setupErrors || []).length > 0) {
      return await finish({ stage: 'green', red, afterGreen: ag, acs: [...done, { n: 'own', verdict: 'STOPPED', stopReason: `after-green specs: ${ag ? ag.setupErrors.join(' · ') : 'the spec-author returned nothing'}` }], check: null, outdated, proof: proofOf() })
    }
    red = red ? { ...red, prove: [red.prove || '', ag.prove || ''].filter(Boolean).join('\n'), afterGreen: ag } : { ...ag, afterGreen: ag }
  }

  // ── Critic — one per criterion, on the squashed tree; a UI block's design-check is evidence (4.6–4.7) ──
  phase('Critic')
  let sheet = null
  for (const d of [...done]) {
    const ac = A.acs.find(a => a.n === d.n)
    if (!ac) continue
    let design = ''
    if (ac.ui) {
      const dc = await sh(`${DESIGN}`, `design:AC${ac.n}`, 'Critic', false)
      design = `\ndesign-check (scripts/check/design-check.sh — evidence for the UI rows):\n${(dc.out || []).join('\n')}\n${dc.last}`
      // the contact sheet after the first green UI block: one look by the person, 15 min, then the round goes on
      if (!sheet && /^RESULT: (PASS|SKIPPED)/.test(dc.last)) {
        const s = await sh(`${DESIGN} --sheet`, 'design:sheet', 'Critic', false)
        sheet = { file: /^SHEET: (.+)$/.exec(s.last || '')?.[1] || null, ac: ac.n, answer: null }
        if (sheet.file) {
          sheet.wait = (async () => {
            for (let k = 0; k < 2; k++) {
              const w = await sh(`${DESIGN} --sheet-wait 450`, `design:sheet-wait#${k + 1}`, 'Critic', false)
              const m = /^ANSWER: (.*)$/.exec(w.last || '')
              if (m) return m[1]
            }
            return null
          })()
        }
      }
    }
    const crit = (x) => agent(
      `Ticket ${KEY}. Worktree: ${TREE}. Work dir: ${WORK}. Criterion AC${ac.n} «${ac.title}».\n` +
        `Its scope: the plan's \`#### AC${ac.n}\` group in ${WORK}/plan.md, plus every \`### Amendments\` line that names one of its steps` +
        `${(ac.fix || []).length ? `, plus these fix items:\n${ac.fix.filter(f => !isRedItem(f)).join('\n')}` : ''}\n` +
        `Built in epochs (each patch checked alone on the base, rationale/epochs.md): ${x.lastResult}.${design}\n` +
        `The implementer's answer:\n${JSON.stringify({ files: x.files, fixed: x.fixed, evidence: x.evidence, notes: x.notes }, null, 2)}`,
      { label: `critic:AC${ac.n}`, phase: 'Critic', agentType: 'impl-critic', schema: CRITIC_SCHEMA },
    )
    let c = (await crit(d)) || (await crit(d))
    const gaps = (q) => (q && q.verdict === 'GAPS' ? q.gaps : [])
    if (gaps(c).length > 0) {
      log(`AC${ac.n}: critic found ${gaps(c).length} gap(s) — one revise on the worktree`)
      const fixR = await agent(
        `${INPUTS}\n\nYou own ONE criterion: AC${ac.n} «${ac.title}» — already built and green. An independent critic found these ` +
          `gaps; close each (build what is missing, or produce the evidence it names), keep \`${FE_CHECK} ac ${ac.n}\` green:\n` +
          `${gaps(c).map(g => `- AC${ac.n} · 🔴 ${g.kind} \`${g.where}\` — ${g.item}: ${g.what} — done: ${g.done}`).join('\n')}\n${ONE_CALL} ` +
          'Never edit, delete, .skip or relax a spec assertion.',
        { label: `critic-revise:AC${ac.n}`, phase: 'Critic', agentType: 'implementer', schema: AC_SCHEMA },
      )
      if (fixR && fixR.verdict === 'PASS') {
        const cat = (k) => [...new Set([...(d[k] || []), ...(fixR[k] || [])])]
        Object.assign(d, { files: cat('files'), evidence: cat('evidence'), fixed: cat('fixed'), notes: cat('notes'), lastResult: fixR.lastResult })
        c = await crit(d)
      }
      if (!fixR || fixR.verdict !== 'PASS' || gaps(c).length > 0) {
        Object.assign(d, { verdict: 'STOPPED', critic: c, stopReason: `critic: ${gaps(c).length} gap(s) after one revise${fixR && fixR.verdict !== 'PASS' ? ` (the revise ended ${fixR.verdict}: ${fixR.stopReason})` : ''}` })
        return await finish({ stage: 'green', red, sheet: sheet && { file: sheet.file }, acs: done, check: null, outdated, proof: proofOf() })
      }
    }
    if (!c) log(`AC${ac.n}: the critic returned nothing — unchecked`)
    d.critic = c || { verdict: 'UNCHECKED', items: [], gaps: [], notes: ['the critic returned nothing'] }
  }
  // the person's answer to the sheet, if one came within 15 min: «Правки: …» is one more revise of that block
  if (sheet && sheet.wait) {
    sheet.answer = await sheet.wait
    delete sheet.wait
    if (sheet.answer && /^Правки/i.test(sheet.answer)) {
      const ac = A.acs.find(a => a.n === sheet.ac)
      const rv = await agent(
        `${INPUTS}\n\nThe person looked at the contact sheet of AC${sheet.ac} «${ac.title}» (${sheet.file}) and asked: ${sheet.answer}\n` +
          `Make exactly that change, keep \`${FE_CHECK} ac ${sheet.ac}\` green, and run \`${DESIGN}\` once — paste its last lines in \`evidence\`. ` +
          `${ONE_CALL} Never edit a spec assertion.`,
        { label: `sheet-revise:AC${sheet.ac}`, phase: 'Critic', agentType: 'implementer', schema: AC_SCHEMA },
      )
      if (!rv || rv.verdict !== 'PASS') {
        return await finish({ stage: 'green', red, sheet: { file: sheet.file, answer: sheet.answer }, acs: [...done.filter(d => d.n !== sheet.ac), { n: sheet.ac, ...(rv || {}), verdict: 'STOPPED', stopReason: `contact-sheet edits: ${rv ? rv.stopReason : 'the agent returned nothing'}` }], check: null, outdated, proof: proofOf() })
      }
    } else if (!sheet.answer) log('contact sheet: no answer in 15 min — the round goes on; the sheet stays for the review report')
  }
  A.sheet = sheet && { file: sheet.file, answer: sheet.answer }
}

// ── Check — tsc · lint · suite · build, once on the finished tree ───────────
// `own ·` items with no criterion to ride with (every criterion already PASS on a retry): one implementer of their own
// an item naming a failed tsc / lint / build step (no spec) belongs to the Check agent, who runs those steps
const ownAll = Array.isArray(A.ownFix) ? A.ownFix : []
const stepFix = [...ownAll.filter(f => !/\.spec\.ts/.test(f)), ...(Array.isArray(A.checkFix) ? A.checkFix : [])]
const ownFix = ownAll.filter(f => /\.spec\.ts/.test(f))
if (ownFix.length > 0) {
  const r = await agent(
    `${INPUTS}\n\nYou own the \`own\` items below — no criterion. Change nothing they do not name:\n${ownFix.join('\n')}\n` +
      `Your check: \`${FE_CHECK} test <the spec each item names>\` until it prints PASS. ${ONE_CALL} Never edit, delete, ` +
      '.skip or relax a spec assertion: a spec that is itself wrong → verdict STOPPED with why.',
    { label: 'green:own', phase: 'Green', agentType: 'implementer', schema: AC_SCHEMA },
  )
  if (!r || r.verdict !== 'PASS') {
    log(`own items: ${r ? r.verdict : 'no answer'} — the flow stops here`)
    return await finish({ stage: 'green', red, acs: [...done, { n: 'own', ...(r || { verdict: 'STOPPED', stopReason: 'the agent returned nothing' }) }], check: null, outdated, proof: proofOf() })
  }
  done.push({ n: 'own', ...r })
}

phase('Check')
const CHECK_PROMPT =
  `You are the Check agent (agents/implementer.md, Role 2). Ticket ${KEY}, worktree ${TREE}. Every criterion ` +
    'is green; now the round\'s one full check.\n' +
    (stepFix.length > 0 ? `An earlier check stopped on these — they are yours to fix first:\n${stepFix.join('\n')}\n` : '') +
    `1. \`bash ${A.ws}/.claude/scripts/ship/ship-preflight.sh ${KEY} --scan-only\`: fix a \`focus\`, \`key-comment\`, ` +
    '`fa-icon` or `lib-css` hit yourself; list a `debug`, `localhost`, `secret` or `stub` hit in `scanAsk` and leave it.\n' +
    `2. \`${FE_CHECK} fix gate\` — eslint --fix + prettier, then tsc → lint → the full suite → ng build; it appends the round ` +
    `to ${WORK}/check.md. ${ONE_CALL}\n` +
    `3. A red step: fix the real error (a type, a lint rule, a build error) in the ticket's code, then run the gate ` +
    'again — at most 3 times. You never edit a `*.spec.ts`: a red spec (the change broke an existing behavior) is a ' +
    'finding, listed in `stillRed` with the failing assertion — the flow stops there and the person decides.'
let check = await agent(CHECK_PROMPT, { label: 'check:gate', phase: 'Check', agentType: 'implementer', schema: CHECK_SCHEMA })

// a stillRed spec whose file or source sibling the plan names (A.planned: Scope/Steps + MODIFIED/REMOVED Target
// basenames — else mapOf()'s scout), or that the spec map owns (L-112), is outdated, not a finding: rewritten
// in-flow, the gate runs once more; a rewrite left red stops without it; only the rest reaches the selector (L-052)
if (check && (check.stillRed || []).length > 0) {
  const planned = Array.isArray(A.planned) ? A.planned : (await mapOf()).basenames
  const owned = (await mapOf()).specs
  const named = s => { const b = specOf(s).slice(specOf(s).lastIndexOf('/') + 1); return planned.some(p => p === b || p === b.replace(/\.spec\.ts$/, '.ts')) || owned.some(p => p.endsWith(b)) }
  const stale = [...new Set(check.stillRed.filter(named).map(specOf))]
  if (stale.length > 0) {
    log(`outdated specs: ${stale.join(', ')} — rewritten in-flow`)
    const w = await rewriteOutdated(stale, 'Check', check.stillRed.join('\n'))
    if (!w || w.red > 0) return await finish({ stage: 'check', red, acs: done, check, outdated: [...outdated, ...stale], proof: proofOf() })
    outdated = [...new Set([...outdated, ...stale])]
    check = await agent(CHECK_PROMPT, { label: 'check:gate', phase: 'Check', agentType: 'implementer', schema: CHECK_SCHEMA })
  }
}
const ok = check && check.result === 'PASS' && check.stillRed.length === 0
return await finish({ stage: ok ? 'done' : 'check', red, acs: done, check, outdated, proof: proofOf() })
