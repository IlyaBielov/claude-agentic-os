export const meta = {
  name: 'plan-critic',
  description: 'Chain-of-Verification critic of one ticket plan: blind questions per criterion from the ticket alone, then checkers answer them against the plan and a premise prover reads the code - returns ranked gaps for the Plan gate',
  whenToUse: 'On a plan that already exists: a second opinion before the Plan gate, or a backtest on history/<KEY>/r<N>/. Step 3 runs the same core inside workflows/plan-panel.js. Read-only; the main loop holds the gate.',
  phases: [
    { title: 'Facts', detail: 'blind CoV questions from the ticket alone (skipped when the caller passes them)' },
    { title: 'Critique', detail: 'CoV checkers answer the questions against the plan ∥ one premise prover · a merger from 2 blocking gaps' },
  ],
}

// ── args ────────────────────────────────────────────────────────────────────
// { key: 'ISTL-1234',
//   ws: workspace root (absolute) — the BE repos are <ws>/ispeedtolead-be and <ws>/istl-monorepo,
//   work: ABSOLUTE dir holding ticket.md + research.md (work/<KEY>/, or history/<KEY>/r<N>/ in a backtest),
//   worktree: ABSOLUTE FE tree as it stands BEFORE this round's code,
//   questions: optional { criteria, peoplesRules } from an earlier run — Facts is then skipped,
//   planText: the plan as markdown (plan-panel) — OR — plan / scenarios: ABSOLUTE paths (a plan on disk),
//   criticType: agent type (default 'plan-critic'), criticBrief: extra text for the critic's prompt }
//
// WHY. Retros 2026-10: of the escapes traced to a step, most were born at Plan — a scenario nobody
// wrote for a boundary, a rule of the ticket's people the plan overrode as a «Decision», a BE «fact»
// written from memory, a person's choice parked in `### Risks` where the gate never asks it. The
// planner cannot see these in its own output. Chain-of-Verification: questions are written BLIND to
// the plan (from the ticket alone), then answered against it, so the plan's reasoning cannot shape them.
// Backtest 2026-10-15 on ISTL-7689 r1 and ISTL-7793 r2: see the comments at MUST_ASK and at q.id.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
for (const k of ['key', 'ws', 'work', 'worktree']) {
  if (!A[k]) throw new Error(`plan-critic: \`${k}\` arg is required`)
}
if (!A.planText && !(A.plan && A.scenarios)) {
  throw new Error('plan-critic: pass `planText`, or `plan` + `scenarios` paths')
}

const KEY = A.key
const WS = A.ws
const WORK = A.work
const TREE = A.worktree
const CRITIC = A.criticType || 'plan-critic'
const BRIEF = A.criticBrief ? `\n\n${A.criticBrief}\n` : ''

// <critic-core> ── shared verbatim with plan-panel.js; system-doctor.sh diffs the two copies.
// Workflow scripts cannot import, and a nested workflow() renders as its own «▸ plan-critic» groups
// beside the parent's phases (the parent's Critique stayed empty) — so the core is copied, not called.
const WHERE =
  `Ticket ${KEY}. Inputs: ${WORK}/research.md (digest · user-context · analysis) and ${WORK}/ticket.md ` +
  `(the full ticket: description, ACs, comments, handoffs). FE code as it stood before this round: ${TREE} ` +
  `(read-only; search it with \`git -C ${TREE} grep -n\`). BE: ${WS}/ispeedtolead-be (Express) and ` +
  `${WS}/istl-monorepo (NestJS) — their truth is origin/dev (\`git -C <repo> grep -n '<x>' origin/dev\`, ` +
  `\`git -C <repo> show origin/dev:<path>\`); the working checkout may lag.`
// ── schemas ─────────────────────────────────────────────────────────────────
const KIND = ['peoples-rule', 'boundary', 'viewer-path', 'removal', 'be-side']
const QUESTIONS_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: {
    criteria: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: {
          ac: { type: 'string' },
          title: { type: 'string' },
          questions: {
            type: 'array', maxItems: 8,
            items: {
              type: 'object', additionalProperties: false,
              properties: {
                kind: { type: 'string', enum: KIND },
                q: { type: 'string' },
                source: { type: 'string' },
              },
              required: ['kind', 'q', 'source'],
            },
          },
        },
        required: ['ac', 'title', 'questions'],
      },
    },
    peoplesRules: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: { who: { type: 'string' }, date: { type: 'string' }, where: { type: 'string' }, quote: { type: 'string' } },
        required: ['who', 'where', 'quote'],
      },
    },
  },
  required: ['criteria', 'peoplesRules'],
}

const GAP = {
  type: 'object', additionalProperties: false,
  properties: {
    ac: { type: 'string' },
    kind: { type: 'string', enum: ['missing-scenario', 'contradicts-ticket', 'hidden-decision', 'false-premise', 'unproven-premise', 'other'] },
    severity: { type: 'string', enum: ['blocking', 'advisory'] },
    owner: { type: 'string', enum: ['planner', 'person'] },
    summary: { type: 'string' },
    evidence: { type: 'string' },
    question: { type: 'string' },
    fix: { type: 'string' },
  },
  required: ['ac', 'kind', 'severity', 'owner', 'summary', 'evidence'],
}
const CHECK_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: {
    answers: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: { id: { type: 'string' }, status: { type: 'string', enum: ['answered', 'gap', 'contradicts'] }, where: { type: 'string' } },
        required: ['id', 'status'],
      },
    },
    gaps: { type: 'array', maxItems: 10, items: GAP },
  },
  required: ['answers', 'gaps'],
}
const PREMISES_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: {
    premises: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: {
          claim: { type: 'string' }, section: { type: 'string' },
          verdict: { type: 'string', enum: ['proved', 'refuted', 'unproven'] }, evidence: { type: 'string' },
        },
        required: ['claim', 'section', 'verdict', 'evidence'],
      },
    },
    gaps: { type: 'array', maxItems: 10, items: GAP },
  },
  required: ['premises', 'gaps'],
}

const MERGE_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: {
    groups: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: { members: { type: 'array', items: { type: 'number' } }, keep: { type: 'number' } },
        required: ['members', 'keep'],
      },
    },
  },
  required: ['groups'],
}

// The blind questions (Chain-of-Verification step 1): from the ticket alone, never the plan.
function askQuestions() {
  return agent(
    `Mode: questions.${BRIEF}\n${WHERE}\n\nDo NOT open plan.md, scenarios.md or any other planner output — ` +
    `the questions must be written blind to the plan. Return the acceptance criteria THIS ROUND owes, in ` +
    `the ticket's order and numbering, with 3–8 questions each: the scope recorded in research.md ` +
    `user-context (a research-gate scope, a QA return, a fix round) binds — a criterion an earlier round ` +
    `already shipped, or one the scope leaves out, gets no entry. A criterion the round adds from a comment ` +
    `or handoff keeps the number of the AC it serves. A ticket without numbered criteria: number them. ` +
    `Return the people's rules that bear on THESE criteria only (≤ 12; who · date · ticket.md:<line> · the ` +
    `exact quote) — the newest word on a point, with the one it overrides when that matters.`,
    { label: 'facts:questions', phase: 'Facts', agentType: CRITIC, schema: QUESTIONS_SCHEMA },
  )
}

// Steps 2–3: checkers answer the questions against the plan ∥ the premise prover; gaps are ranked.
async function critique(questions, planRef) {
  const nQ = questions.criteria.reduce((n, c) => n + c.questions.length, 0)
  log(`Critique: ${questions.criteria.length} criteria · ${nQ} questions · ${questions.peoplesRules.length} people's rules`)
  const rulesBlock = questions.peoplesRules.length
    ? questions.peoplesRules.map(r => `- ${r.who}${r.date ? ' · ' + r.date : ''} · ${r.where} — «${r.quote}»`).join('\n')
    : '- none found'

  // ── Critique ────────────────────────────────────────────────────────────────
  phase('Critique')

  // Questions get stable ids so a checker's answer maps back; criteria are split into ≤ 3 chunks so a long
  // ticket does not drown one checker, and a short one costs one agent.
  // Ids by position, not by AC: two round items can serve one criterion (ISTL-7689: both under AC9), and
  // an AC-based id then names two questions.
  questions.criteria.forEach((c, ci) => c.questions.forEach((q, qi) => { q.id = `Q${ci + 1}.${qi + 1}` }))
  const CHUNKS = Math.min(3, Math.ceil(questions.criteria.length / 3))
  const chunks = Array.from({ length: CHUNKS }, (_, i) => questions.criteria.filter((_, ci) => ci % CHUNKS === i))

  const renderQs = cs => cs.map(c =>
    `${c.ac} «${c.title}»\n` + c.questions.map(q => `  [${q.id}] (${q.kind}) ${q.q}  ← ${q.source}`).join('\n'),
  ).join('\n')

  const critique = await parallel([
    ...chunks.map((cs, i) => () => agent(
      `Mode: check.${BRIEF}\n${WHERE}\n\n${planRef}\n\nPeople's rules found on the ticket:\n${rulesBlock}\n\n` +
      `Answer EVERY question below against the plan (id → answered | gap | contradicts, with where), then ` +
      `return the gaps — ONLY for the criteria below (other checkers own the rest), and a gap's \`ac\` is ` +
      `one of their ids verbatim (${cs.map(c => c.ac).join(', ')}).\n\n${renderQs(cs)}`,
      { label: `check:${cs.map(c => c.ac).join(',')}#${i + 1}`, phase: 'Critique', agentType: CRITIC, schema: CHECK_SCHEMA },
    ).then(r => ({ kind: 'check', i, r }))),
    () => agent(
      `Mode: premises.${BRIEF}\n${WHERE}\n\n${planRef}\n\nProve or refute every premise the plan's Decisions, ` +
      `Open questions, Risks, scope cuts and «as today» Thens rest on. A gap's \`ac\` is one of ` +
      `${questions.criteria.map(c => c.ac).join(', ')} verbatim, or \`plan\` when it belongs to none.`,
      { label: 'check:premises', phase: 'Critique', agentType: CRITIC, schema: PREMISES_SCHEMA },
    ).then(r => ({ kind: 'premises', r })),
  ])

  const coverageGaps = []
  const gaps = []
  const answers = []
  let premises = []
  critique.forEach((slot, i) => {
    const label = i < chunks.length ? `check:${chunks[i].map(c => c.ac).join(',')}#${i + 1}` : 'check:premises'
    if (!slot || !slot.r) { coverageGaps.push(label); return }
    if (slot.kind === 'check') answers.push(...(slot.r.answers || []))
    else premises = slot.r.premises || []
    for (const g of (slot.r.gaps || [])) gaps.push({ ...g, by: label })
  })
  // An unanswered question is a coverage gap of the checker, never «answered».
  const allIds = questions.criteria.flatMap(c => c.questions.map(q => q.id))
  const answeredIds = new Set(answers.map(a => a.id))
  const unanswered = allIds.filter(id => !answeredIds.has(id))
  if (unanswered.length) log(`⚠ ${unanswered.length} question(s) got no answer from their checker: ${unanswered.join(', ')}`)

  // A refuted premise is a gap whether or not the prover remembered to raise one. ISTL-7793 backtest run 2:
  // the prover REFUTED «the local BE has no target_area_required … a real-400 check is user's call» with
  // origin/dev's file:line, raised no gap for it, and the gate would have stayed silent. The merger folds
  // the copy when the prover did raise one. A premise under Risks / Decisions / Open questions is the
  // person's (the gate asks a choice built on it); one under a step or a Then is the planner's to fix.
  for (const p of premises.filter(x => x.verdict === 'refuted')) {
    gaps.push({
      ac: 'plan', kind: 'false-premise', severity: 'blocking',
      owner: /risk|decision|open|scope|out of/i.test(p.section) ? 'person' : 'planner',
      summary: `Refuted premise: ${p.claim}`, evidence: p.evidence, by: 'premises:refuted',
    })
  }

  // Severity is not the critic's call for three kinds: each one means the gate would ask the person a
  // wrong question or none at all, and asking costs one dispute while missing it costs a round. The 7793
  // backtest: two checkers found the «sync the BE or mock the 400» choice parked in Risks and BOTH rated
  // it advisory — the gate would not have asked it, and Verify ran twice.
  const MUST_ASK = ['hidden-decision', 'contradicts-ticket', 'false-premise']
  for (const g of gaps) if (MUST_ASK.includes(g.kind)) g.severity = 'blocking'

  // Dedupe by criterion + kind + normalized summary head — two checkers can name one gap.
  const norm = s => String(s || '').toLowerCase().replace(/[^a-zа-яіїєґ0-9]+/gi, ' ').trim().slice(0, 60)
  const seen = new Map()
  for (const g of gaps) {
    const k = `${g.ac}|${g.kind}|${norm(g.summary)}`
    if (!seen.has(k)) seen.set(k, g)
    else if (g.severity === 'blocking') seen.get(k).severity = 'blocking'
  }
  let uniq = [...seen.values()]

  // Two checkers and the premise prover often name ONE defect in three wordings under three criteria —
  // a text key cannot see that, and the gate asks only 3 disputes. From 2 blocking gaps, one cheap
  // merger groups duplicates; the grouping is applied here in JS, and a gap it leaves out survives as is
  // (a merger never drops a gap). A merged gap is person-owned when any of its copies is.
  if (uniq.filter(g => g.severity === 'blocking').length > 1) {
    const m = await agent(
      `Group the review gaps below that name the SAME defect of a plan (the same missing behavior, the same ` +
      `contradiction, the same wrong premise), however worded and whichever criterion they cite. Every index ` +
      `belongs to exactly one group; a gap with no duplicate is a group of one. \`keep\` = the member whose ` +
      `wording is the most concrete. Do not judge the gaps, only group them.\n\n` +
      uniq.map((g, i) => `#${i} [${g.ac} · ${g.kind} · ${g.owner} · ${g.severity}] ${g.summary}`).join('\n'),
      { label: 'merge:duplicates', phase: 'Critique', model: 'sonnet', effort: 'low', schema: MERGE_SCHEMA },
    )
    if (m && Array.isArray(m.groups)) {
      const used = new Set()
      const out = []
      for (const gr of m.groups) {
        const idx = (gr.members || []).filter(i => Number.isInteger(i) && uniq[i] && !used.has(i))
        if (!idx.length) continue
        idx.forEach(i => used.add(i))
        const keep = idx.includes(gr.keep) ? gr.keep : idx[0]
        const copies = idx.map(i => uniq[i])
        out.push({
          ...uniq[keep],
          severity: copies.some(c => c.severity === 'blocking') ? 'blocking' : uniq[keep].severity,
          owner: copies.some(c => c.owner === 'person') ? 'person' : uniq[keep].owner,
          question: uniq[keep].question || (copies.find(c => c.question) || {}).question,
          fix: uniq[keep].fix || (copies.find(c => c.fix) || {}).fix,
          acs: [...new Set(copies.map(c => c.ac))],
          copies: copies.length,
        })
      }
      uniq.forEach((g, i) => { if (!used.has(i)) out.push(g) })
      log(`Merged ${uniq.length} gaps into ${out.length}.`)
      uniq = out
    } else log('⚠ the merger died — gaps stay unmerged')
  }
  const rank = g => (g.severity === 'blocking' ? 0 : 2) + (g.owner === 'person' ? 0 : 1)
  uniq.sort((a, b) => rank(a) - rank(b))

  const plannerGaps = uniq.filter(g => g.owner === 'planner' && g.severity === 'blocking')
  const personGaps = uniq.filter(g => g.owner === 'person' && g.severity === 'blocking')
  const advisory = uniq.filter(g => g.severity !== 'blocking')

  // ── Synthesize (plain JS — formatting a known list is not judgement) ───────
  const line = g => `- **${g.ac}** · ${g.kind} · ${g.owner} — ${g.summary}\n  ↳ ${g.evidence}` +
    (g.question ? `\n  ❓ ${g.question}` : '') + (g.fix ? `\n  ✎ ${g.fix}` : '')
  const sec = (t, xs, r) => xs.length ? `\n### ${t}\n${xs.map(r || line).join('\n')}\n` : ''

  const refutedP = premises.filter(p => p.verdict !== 'proved')
  const markdown =
    `## Plan critic (${questions.criteria.length} criteria · ${nQ} questions · ${premises.length} premises)\n` +
    sec('🔴 Person-owned blocking — gate disputes', personGaps) +
    sec('🔴 Planner-owned blocking', plannerGaps) +
    sec('🟡 Advisory', advisory) +
    sec('Premises refuted / unproven', refutedP, p => `- ${p.verdict} — ${p.claim} _(${p.section})_ ↳ ${p.evidence}`) +
    sec("People's rules on the ticket", questions.peoplesRules, r => `- ${r.who}${r.date ? ' · ' + r.date : ''} · ${r.where} — «${r.quote}»`) +
    (coverageGaps.length ? `\n### ⚠ Coverage gaps (the checker died — NOT clean)\n${coverageGaps.map(c => `- ${c}`).join('\n')}\n` : '') +
    (unanswered.length ? `\n### ⚠ Unanswered questions\n- ${unanswered.join(', ')}\n` : '')

  return { questions, plannerGaps, personGaps, advisory, premises, answers, unanswered, coverageGaps, markdown }
}
// </critic-core>

// ── Facts ───────────────────────────────────────────────────────────────────
let questions = A.questions || null
if (!questions) {
  phase('Facts')
  questions = await askQuestions()
}
if (!questions || !(questions.criteria || []).length) {
  throw new Error('plan-critic: the questions reader returned nothing — no Chain-of-Verification without it')
}
const planRef = A.planText
  ? `The plan (scenarios + Spec map are the region between <!-- scenarios.md --> delimiters):\n\n${A.planText}`
  : `The plan: ${A.plan} · the scenarios + Spec map: ${A.scenarios}. Read both in full.`

return await critique(questions, planRef)
