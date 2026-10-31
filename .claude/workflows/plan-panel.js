export const meta = {
  name: 'plan-panel',
  description: 'Plan a ticket: blind CoV questions and the BE contract first, ONE planner with them inline, the Chain-of-Verification critic over its output, one revise pass - returns the plan and the disputes for the Plan gate',
  whenToUse: 'Step 2 (Plan) of the /dev-* flow. The main loop saves the plan and holds the gate.',
  phases: [
    { title: 'Facts', detail: 'вимоги з тікета ∥ blind CoV questions (awaited only by the Critique) ∥ the BE contract on origin/dev ∥ the code map (unless the caller passes one) → living spec ∥ unit-test map ∥ e2e-test map (each with how the feature works today)' },
    { title: 'Plan', detail: 'ONE planner with the facts inline' },
    { title: 'Critique', detail: 'CoV checkers answer the questions against the plan ∥ one premise prover · a merger from 2 blocking gaps' },
    { title: 'Revise', detail: 'ONE planner pass over the planner-owned blocking gaps — skipped when there are none' },
    { title: 'Save', detail: 'the full result → work/<KEY>/plan.result.json + plan.md · scenarios.md · plan-critic.md (wf-result.sh); the main loop gets verdict + ≤ 10 lines' },
  ],
}

// ── args ────────────────────────────────────────────────────────────────────
// { key: 'ISTL-1234',
//   ws: workspace root (absolute) — the BE repos are <ws>/ispeedtolead-be and <ws>/istl-monorepo,
//   work: ABSOLUTE dir holding ticket.md + research.md (work/<KEY>/, or history/<KEY>/r<N>/ in a backtest),
//   worktree: ABSOLUTE FE tree as it stands BEFORE this round's code,
//   plannerPrompt: the prompt /dev-plan step 2 composes (rules, lessons, the retro path…) — REQUIRED,
//   map: optional — the file:line map + claude-db rows /dev-plan already has (a re-plan's ### Index, or
//        research.md's analysis rows); without it the scout runs in Facts, in parallel with the readers,
//   specs: optional — the living-spec dir (default <ws>/.claude/specs; a backtest passes a snapshot),
//   hot: optional — `freshness.sh <KEY> hot` output (files dev changed that main lacks),
//   precedent: optional — `claude-db.sh precedent --key <KEY>` output (similar past tickets, living-spec
//        requirements and lessons, by content — FTS5 over history/ + specs/),
//   plannerModel / plannerEffort: optional — a planner model / effort override,
//   lane: optional — 'S' (/dev-plan step 2's S-lane, 2026-10-16 user): Facts + ONE planner, no blind
//        questions, no Critique, no Revise — the plan returns with empty disputes and markdown saying so,
//   criticType: agent type (default 'plan-critic'), criticBrief: extra text for the critic's prompt,
//   budget: optional — 'warn' | 'block' (/dev-plan passes its PLAN_BUDGET; absent = the old panel, os-rebuild
//        step 2): the planner gets planner.md § Budget, the BE reader returns the FE↔BE table, the checkers
//        follow plan-critic.md § Budget, and a planner-owned missing-scenario gap with no ticket.md quote is advisory }
//
// WHY. Retros 2026-10: of the escapes traced to a step, most were born at Plan — a scenario nobody
// wrote for a boundary, a rule of the ticket's people the plan overrode as a «Decision», a BE «fact»
// written from memory, a person's choice parked in `### Risks` where the gate never asks it. The
// planner cannot see these in its own output. Chain-of-Verification: questions are written BLIND to
// the plan (from the ticket alone), then answered against it, so the plan's reasoning cannot shape them.
// Backtest 2026-10-15 on ISTL-7689 r1 and ISTL-7793 r2: see the comments at MUST_ASK and at q.id.
//
// The questions are written ONCE, blind to the plan, before the planner: the planner gets the people's
// rules they found as facts, and the critic answers the same questions against the plan afterwards.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
for (const k of ['key', 'ws', 'work', 'worktree', 'plannerPrompt']) {
  if (!A[k]) throw new Error(`plan-panel: \`${k}\` arg is required`)
}
const KEY = A.key
const WS = A.ws
const WORK = A.work
const TREE = A.worktree
const CRITIC = A.criticType || 'plan-critic'
const BRIEF = A.criticBrief ? `\n\n${A.criticBrief}\n` : ''
const SPECS = A.specs || `${WS}/.claude/specs`
const S_LANE = A.lane === 'S'
const BUDGET = A.budget === 'warn' || A.budget === 'block' ? A.budget : ''
const PLANNER_OPTS = { ...(A.plannerModel ? { model: A.plannerModel } : {}), ...(A.plannerEffort ? { effort: A.plannerEffort } : {}) }

// ── the critic core ─────────────────────────────────────────────────────────
// Inline, not a nested workflow(): a nested one renders as its own «▸ …» groups beside the parent's
// phases (the parent's Critique stayed empty).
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
// § Lesson checks run in their own slot: an overflow there must not kill the premise proofs.
const LESSONS_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: {
    checks: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: { id: { type: 'string' }, status: { type: 'string', enum: ['pass', 'gap', 'n/a'] }, evidence: { type: 'string' } },
        required: ['id', 'status', 'evidence'],
      },
    },
    gaps: { type: 'array', maxItems: 12, items: GAP },
  },
  required: ['checks', 'gaps'],
}

const SETTLED_SCHEMA = {
  type: 'object', additionalProperties: false,
  properties: {
    verdicts: {
      type: 'array',
      items: {
        type: 'object', additionalProperties: false,
        properties: { index: { type: 'number' }, settled: { type: 'boolean' }, where: { type: 'string' }, quote: { type: 'string' } },
        required: ['index', 'settled', 'where', 'quote'],
      },
    },
  },
  required: ['verdicts'],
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
      (BUDGET ? `PLAN_BUDGET is on: plan-critic.md § Budget binds — «covered by the same test <name>» or «accepted risk, ` +
        `a line in Ризики» answers a question; a gap blocks only with a ticket.md quote; an FE↔BE row marked ` +
        `\`розбіжність\` is a \`contradicts\`.\n\n` : '') +
      `Answer EVERY question below against the plan (id → answered | gap | contradicts, with where), then ` +
      `return the gaps — ONLY for the criteria below (other checkers own the rest), and a gap's \`ac\` is ` +
      `one of their ids verbatim (${cs.map(c => c.ac).join(', ')}). At most 10 gaps, blocking first.\n\n${renderQs(cs)}`,
      { label: `check:${cs.map(c => c.ac).join(',')}#${i + 1}`, phase: 'Critique', agentType: CRITIC, schema: CHECK_SCHEMA },
    ).then(r => ({ kind: 'check', i, r }))),
    () => agent(
      `Mode: premises.${BRIEF}\n${WHERE}\n\n${planRef}\n\nProve or refute every premise the plan's Decisions, ` +
      `Open questions, Risks, scope cuts and «as today» Thens rest on (§ Lesson checks run in another slot — ` +
      `skip them). A gap's \`ac\` is one of ` +
      `${questions.criteria.map(c => c.ac).join(', ')} verbatim, or \`plan\` when it belongs to none. At most ` +
      `10 gaps, blocking first.`,
      { label: 'check:premises', phase: 'Critique', agentType: CRITIC, schema: PREMISES_SCHEMA },
    ).then(r => ({ kind: 'premises', r })),
    () => agent(
      `Mode: lessons.${BRIEF}\n${WHERE}\n\n${planRef}\n\nRun every item of § Lesson checks against the plan and ` +
      `the code (id → pass | gap | n/a, with evidence). A gap's \`ac\` is one of ` +
      `${questions.criteria.map(c => c.ac).join(', ')} verbatim, or \`plan\` when it belongs to none. At most ` +
      `12 gaps, blocking first.`,
      { label: 'check:lessons', phase: 'Critique', agentType: CRITIC, schema: LESSONS_SCHEMA },
    ).then(r => ({ kind: 'lessons', r })),
  ])

  const coverageGaps = []
  const gaps = []
  const answers = []
  let premises = []
  const lessonChecks = []
  critique.forEach((slot, i) => {
    const label = i < chunks.length ? `check:${chunks[i].map(c => c.ac).join(',')}#${i + 1}`
      : i === chunks.length ? 'check:premises' : 'check:lessons'
    if (!slot || !slot.r) { coverageGaps.push(label); return }
    if (slot.kind === 'check') answers.push(...(slot.r.answers || []).map(x => ({ ...x, by: label })))
    else if (slot.kind === 'premises') premises = slot.r.premises || []
    else if (slot.kind === 'lessons') lessonChecks.push(...(slot.r.checks || []))
    for (const g of (slot.r.gaps || [])) gaps.push({ ...g, by: label })
  })
  // A `gap` / `contradicts` answer (or a lesson check `gap`) is a gap whether or not the checker raised one — the
  // same failure the refuted-premise fallback below guards. A criterion its checker already raised a gap for is
  // left to that gap (the merger folds near-copies).
  const qById = new Map(questions.criteria.flatMap(c => c.questions.map(q => [q.id, { q, ac: c.ac }])))
  for (const x of answers.filter(x => x.status === 'gap' || x.status === 'contradicts')) {
    const src = qById.get(x.id)
    const person = x.status === 'contradicts'
    const kind = person ? 'contradicts-ticket' : 'missing-scenario'
    // only a blocking gap of the same kind on that criterion stands for it — an advisory «rename» does not
    if (!src || gaps.some(g => g.by === x.by && g.ac === src.ac && g.severity === 'blocking' && g.kind === kind)) continue
    gaps.push({
      ac: src.ac, kind, severity: 'blocking',
      owner: person ? 'person' : 'planner', by: `${x.by}:answer`,
      summary: `[${x.id}] ${src.q.q}`, evidence: `${x.where || 'the plan has no answer'} ← ${src.q.source}`,
      ...(person ? { question: `${src.q.q} (${src.q.source})` } : { fix: `answer ${x.id} in the plan: ${src.q.q}` }),
    })
  }
  const lessonText = gaps.filter(g => g.by === 'check:lessons').map(g => `${g.summary} ${g.evidence}`).join(' ')
  for (const c of lessonChecks.filter(c => c.status === 'gap' && !lessonText.includes(c.id))) {
    gaps.push({ ac: 'plan', kind: 'other', severity: 'blocking', owner: 'planner', by: 'check:lessons:check',
      summary: `Lesson ${c.id} not met`, evidence: c.evidence, fix: `apply ${c.id} (agents/plan-critic.md § Lesson checks)` })
  }
  // An unanswered question is a coverage gap of the checker, never «answered».
  const allIds = questions.criteria.flatMap(c => c.questions.map(q => q.id))
  const answeredIds = new Set(answers.map(a => a.id))
  const unanswered = allIds.filter(id => !answeredIds.has(id))
  if (unanswered.length) log(`⚠ ${unanswered.length} question(s) got no answer from their checker: ${unanswered.join(', ')}`)

  // A refuted premise is a gap whether or not the prover remembered to raise one. ISTL-7793 backtest run 2:
  // the prover REFUTED «the local BE has no target_area_required … a real-400 check is user's call» with
  // origin/dev's file:line, raised no gap for it, and the gate would have stayed silent. The merger folds
  // the copy when the prover did raise one. A refuted premise is a FACT the planner corrects, wherever it sits:
  // «the code says otherwise — what do we do?» asked the person what the revise pass can answer (rules/flow-phase-report.md
  // § 3). A real choice the corrected fact leaves open comes back from the revise as an Open question.
  for (const p of premises.filter(x => x.verdict === 'refuted')) {
    gaps.push({
      ac: 'plan', kind: 'false-premise', severity: 'blocking', owner: 'planner',
      summary: `Refuted premise (${p.section}): ${p.claim}`, evidence: p.evidence, by: 'premises:refuted',
    })
  }
  for (const g of gaps) if (g.kind === 'false-premise') g.owner = 'planner'

  // PLAN_BUDGET on (plan-critic.md § Budget): the critic does not dictate scenarios — a missing scenario blocks only
  // when the ticket itself describes the behavior, so a planner-owned missing-scenario gap with no ticket.md quote
  // in its evidence or summary goes to the advisory list. Off → nothing changes.
  if (BUDGET) for (const g of gaps) {
    if (g.kind === 'missing-scenario' && g.owner !== 'person' && g.severity === 'blocking' && !/ticket\.md:\d+/.test(`${g.summary} ${g.evidence}`)) g.severity = 'advisory'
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
    if (!seen.has(k)) { seen.set(k, g); continue }
    const e = seen.get(k)                       // same rule as the merger: person-owned when any copy is
    if (g.severity === 'blocking') e.severity = 'blocking'
    if (g.owner === 'person') e.owner = 'person'
    e.question = e.question || g.question
    e.fix = e.fix || g.fix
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
        // a person's question folded under a refuted-premise wording keeps its kind and question: the re-own of
        // false premises below must not silence it
        const asked = copies.find(c => c.owner === 'person' && c.kind !== 'false-premise')
        out.push({
          ...uniq[keep],
          ...(asked && uniq[keep].kind === 'false-premise' ? { kind: asked.kind, question: asked.question } : {}),
          severity: copies.some(c => c.severity === 'blocking') ? 'blocking' : uniq[keep].severity,
          owner: copies.some(c => c.owner === 'person') ? 'person' : uniq[keep].owner,
          question: (asked && uniq[keep].kind === 'false-premise' ? asked.question : uniq[keep].question) || (copies.find(c => c.question) || {}).question,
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
  // the merger's «person when any copy is» must not undo the rule above: a refuted premise is a fact the revise corrects (L-040)
  for (const g of uniq) if (g.kind === 'false-premise') g.owner = 'planner'
  // A person-owned gap the ticket, the Slack sweep, the standing decisions or an earlier gate answer already
  // settles is no question (rules/flow-phase-report.md § 3): ISTL-7711 r2's plan gate re-asked three Research-gate
  // answers. One cheap reader looks each up; a settled gap becomes the planner's, with the source as its fix.
  // contradicts-ticket is left out: the ticket IS its source (the rule the plan departs from), never its answer
  const askable = uniq.filter(g => g.owner === 'person' && g.severity === 'blocking' && g.kind !== 'contradicts-ticket')
  if (askable.length) {
    const t = await agent(
      `Ticket ${KEY}. For each question below, decide whether it is ALREADY ANSWERED by one of: ${WORK}/ticket.md ` +
      `(description, ACs, comments — the newest word on a point wins), the \`slack-sweep\` and \`user-context\` sections ` +
      `of ${WORK}/research.md, or a \`… gate:\` line of ${WORK}/state.md (the person's earlier answers, any phase). ` +
      `Answered = the source states the choice itself, not just a related fact. Quote it exactly with where. Read only ` +
      `those three files; do not judge whether the answer is good.\n\n` +
      askable.map((g, i) => `#${i} [${g.ac} · ${g.kind}] ${g.question || g.summary}`).join('\n'),
      { label: 'triage:settled', phase: 'Critique', model: 'sonnet', effort: 'low', schema: SETTLED_SCHEMA },
    )
    const byI = new Map(((t && t.verdicts) || []).map(v => [v.index, v]))
    askable.forEach((g, i) => {
      const v = byI.get(i)
      if (!v || !v.settled || !v.quote || !v.where) return
      g.owner = 'planner'
      g.settledBy = `${v.where} — «${v.quote}»`
      g.fix = `already decided — plan it exactly as ${v.where} says: «${v.quote}»`
    })
    const n = askable.filter(g => g.settledBy).length
    log(t ? `Triage: ${n} of ${askable.length} person question(s) already answered — handed to the revise.` : '⚠ the triage reader died — every person question stays')
  }
  const rank = g => (g.severity === 'blocking' ? 0 : 2) + (g.owner === 'person' ? 0 : 1)
  uniq.sort((a, b) => rank(a) - rank(b))

  const plannerGaps = uniq.filter(g => g.owner === 'planner' && g.severity === 'blocking')
  const personGaps = uniq.filter(g => g.owner === 'person' && g.severity === 'blocking')
  const advisory = uniq.filter(g => g.severity !== 'blocking')

  // ── Synthesize (plain JS — formatting a known list is not judgement) ───────
  const line = g => `- **${g.ac}** · ${g.kind} · ${g.owner} — ${g.summary}\n  ↳ ${g.evidence}` +
    (g.settledBy ? `\n  ✔ settled: ${g.settledBy}` : g.question ? `\n  ❓ ${g.question}` : '') + (g.fix ? `\n  ✎ ${g.fix}` : '')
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

// ── Facts ───────────────────────────────────────────────────────────────────
// The scout runs HERE, next to the two readers: the planner used to start cold or wait for a serial
// scout pass. ISTL-7793 backtest without a map: the planner alone ran 15+ min and 130+ tool calls, most
// of it discovery the scout answers from the index.
phase('Facts')
// The code map feeds two TEST scouts (unit · e2e), chained after it inside one branch: the map takes
// ~40 s and the blind questions ~3 min, so the test scouts finish inside the questions' shadow and cost
// no wall time. Measured on the ISTL-7793 backtest: the planner spent 8.7 of its 13.4 min in 132 tool
// calls of discovery — 30 of them in e2e-tests, the rest locating FE code and specs. What the scouts
// hand over is also what spec-author (Implement) and verify (Review) would otherwise hunt for again: the
// Brief carries it (/dev-plan step 3).
const mapAndTests = async () => {
  const map = A.map || await agent(
    `Read ${WORK}/ticket.md and ${WORK}/research.md (digest + analysis). Locate in the FE tree ${TREE} the ` +
    `components / services / stores / routes / styles the ticket touches — index first (\`bash ` +
    `${WS}/.claude/scripts/index/claude-db.sh find|component|service|uses|route <name>\`; it indexes origin/main, ` +
    `so confirm each row in the tree with \`git -C ${TREE} grep -n\`), grep only for what it cannot answer. ` +
    `For each symbol you land on add its \`claude-db.sh uses\` rows (who injects / renders it). Return a ` +
    `deduplicated file:line map, one line each: \`path:line — what it is\`, ≤ 60 lines.`,
    { label: 'facts:scout-map', phase: 'Facts', agentType: 'scout' },
  )
  if (!map) return { map: null, unitMap: null, e2eMap: null, specMap: null }
  const [unitMap, e2eMap, specMap] = await Promise.all([
    agent(
      `The FE code a ticket touches (tree ${TREE}):\n${map}\n\nYou map the UNIT tests next to that code — read ` +
      `only, no judgement. For each source file above: its *.spec.ts (\`git -C ${TREE} ls-files '<dir>/*.spec.ts'\`) ` +
      `or \`none\`; inside each existing spec, the describe / it titles that exercise the symbols above ` +
      `(\`git -C ${TREE} grep -n "describe(\\|it(" -- <spec>\`) with line numbers, and for each one the ` +
      `behavior it pins in one line (\`given … → …\`, read the it body when the title does not say it) — ` +
      `that is how the feature works TODAY, as the tests prove it; how its dependencies are ` +
      `faked (TestBed providers, the fake / Mocked<T> objects, shared test helpers or fixtures it imports — path:line); ` +
      `and for a store or service, the spec that already tests a sibling method the ticket will change. Last, ` +
      `which living specs cite each spec file: \`git -C ${WS} grep -n '<spec file name>' -- .claude/specs\`. ` +
      `Return markdown, one block per source file, ≤ 50 lines, path:line on every row.`,
      { label: 'facts:unit-tests', phase: 'Facts', agentType: 'scout' },
    ),
    agent(
      `The FE code a ticket touches (tree ${TREE}):\n${map}\n\nYou map the company E2E tests that reach that ` +
      `code — read only, no judgement. The e2e repo is ${WS}/e2e-tests (search with \`git -C ${WS}/e2e-tests ` +
      `grep -n\`, list with \`ls-files\`). For each component selector (\`app-…\`), route, \`data-testid\` / ` +
      `\`data-test*\` value and visible label the files above render: the Page Object lines under \`pages/**\` ` +
      `that locate it (path:line) and the UI specs under \`tests/ISTL/UI/**\` that use those Page Objects, with ` +
      `their test ids and, per test, the user path it drives and what it asserts in one line (how the ` +
      `feature behaves today in the browser). Then the test-id vocabulary for this area (the e2e repo's test-id-registry.json: the domain ` +
      `and groups that fit, path:line), and the API-client methods a test would arrange its data with ` +
      `(\`utils/clients/**\`: the request builders for the entities the ticket touches, path:line, and the ` +
      `fields their body types lack). Return markdown, ≤ 50 lines, path:line on every row; nothing found for a ` +
      `selector → say \`no test reaches it\`.`,
      { label: 'facts:e2e-tests', phase: 'Facts', agentType: 'scout' },
    ),
    agent(
      `The FE code a ticket touches (tree ${TREE}):\n${map}\n\nYou read the LIVING SPECS — the deployed truth ` +
      `of what the FE does, one folder per capability under ${SPECS}/ (\`<capability>/spec.md\`, the registry ` +
      `in ${SPECS}/README.md) — read only, no judgement. Find the capabilities this code belongs to: the ` +
      `registry rows, and \`git -C ${SPECS} grep -n '<file or component name>'\` for each file ` +
      `above (Provenance lines and scenarios cite spec files and components). For each capability found: the ` +
      `requirements that bear on these files — the \`### Requirement:\` name VERBATIM (a MODIFIED / REMOVED ` +
      `must match it), its SHALL sentence, its scenario names and its \`_Provenance:_\` test ids — with ` +
      `spec.md:line. Last, any OTHER capability whose spec cites a spec file of these components (a plan ` +
      `that touches it must declare it). Return markdown, ≤ 60 lines; none found → \`new capability\`.`,
      { label: 'facts:living-spec', phase: 'Facts', agentType: 'scout' },
    ),
  ])
  return { map, unitMap, e2eMap, specMap }
}

// The planner does NOT wait for the blind questions: they are the critic's input, and on the 7793
// backtest they were the Facts long pole (3.5 min against ~1.9 for map → specs/tests). The planner only
// needs the вимоги з тікета, which one sonnet reader extracts in about a minute; the questions keep
// running beside the planner and are awaited only before the Critique.
const questionsP = S_LANE ? null : askQuestions()
const [requirements, beContract, found] = await Promise.all([
  agent(
    `${WHERE}\n\nList the вимоги з тікета: every concrete rule someone on the ticket wrote about what a user ` +
    `sees or what the system does — a condition, a formula, a copy text, who sees what — in the description, ` +
    `the ACs, comments and handoffs, for the criteria THIS round owes (research.md user-context binds the ` +
    `scope). One line each: \`- <who> · <date> · ticket.md:<line> — «<exact quote>»\`, the newest word on a ` +
    `point with the one it overrides. ≤ 12 lines, nothing else. Read only research.md and ticket.md.`,
    { label: 'facts:requirements', phase: 'Facts', model: 'sonnet', effort: 'low' },
  ),
  agent(
    `${WHERE}\n\nYou are a BE contract reader for the FE planner. From research.md + ticket.md list every ` +
    `endpoint, field, status code and error type the ticket's behavior depends on. For each, read the ` +
    `handler and its guards on origin/dev and report: the route, the guard condition verbatim with ` +
    `file:line, what it returns for each case the ticket cares about, and whether the working checkout ` +
    `has it (grep HEAD vs origin/dev). A behavior the ticket expects that origin/dev lacks: say so. Plain ` +
    `markdown, ≤ 40 lines, file:line on every row. Read-only: git grep / git show / Read only.` +
    (BUDGET ? `\n\nThen the FE↔BE table, one row per field the FE sends or reads: ` +
      `\`| поле | тип FE | тип BE | валідація FE | валідація BE | джерело (file:line) |\` — the FE side from the ` +
      `worktree's model / form / service, the BE side from the DTO / schema / handler on origin/dev. A row whose ` +
      `two sides differ (a type, a default, null vs a value, a bound) ends with \`розбіжність: <FE> vs <BE>\`.` : ''),
    { label: 'facts:be-contract', phase: 'Facts', agentType: 'scout', model: 'sonnet' },
  ),
  mapAndTests(),
])
const { map, unitMap, e2eMap, specMap } = found || {}
const got = x => (x ? 'ok' : 'MISSING')
log(`Facts for the planner: вимоги ${got(requirements)} · BE contract ${got(beContract)} · code map ` +
  `${A.map ? 'from the caller' : got(map)} · living spec ${got(specMap)} · unit tests ${got(unitMap)} · e2e ${got(e2eMap)}`)

const rules = requirements || '- (the reader died — find them in ticket.md yourself)'

// ── Plan ────────────────────────────────────────────────────────────────────
phase('Plan')
const planText = await agent(
  `${A.plannerPrompt}\n\n` +
  `--- Facts gathered before you (independent readers; cite them, do not re-derive) ---\n` +
  `Вимоги з тікета (who wrote what a user sees — a plan that departs from one is an ` +
  `Open question to the ticket's reporter, never a Decision; planner.md Hard rule 4):\n${rules}\n\n` +
  `BE contract on origin/dev:\n${beContract || '(the reader died — check the BE yourself)'}\n\n` +
  `Code map — START here, open the cited files directly; search only for what it does not cover, and ` +
  `match each file against the rules' \`paths:\` frontmatter for the binding-rule list:\n` +
  `${map || '(no map — the scout died; discover the code yourself)'}\n\n` +
  `How it works TODAY — the living spec (requirement names verbatim, their scenarios and test ids): your ` +
  `«Already true» line and every MODIFIED / REMOVED name come from here:\n${specMap || '(not read — read the capability spec yourself)'}\n\n` +
  `Unit tests next to that code (what each pins today, how deps are faked) — extend these ` +
  `before inventing new spec files or fakes:\n${unitMap || '(not mapped — find them yourself)'}\n\n` +
  `E2E tests that reach that code (Page Objects, UI specs with ids, the id vocabulary, the API client to ` +
  `arrange data) — your verify·e2e Targets and ### e2e to check start here:\n${e2eMap || '(not mapped — read e2e-tests yourself)'}\n` +
  (A.precedent ? `\nSimilar past work (claude-db.sh precedent, by content — read a cited file only when it bears ` +
    `on this ticket; it is context, never a decision to copy):\n${A.precedent}\n` : '') +
  (BUDGET ? `\nPLAN_BUDGET=${BUDGET}: the plan budget is ON — follow planner.md § Budget (tiers, caps, the cut order ` +
    `into \`### Ризики, не перевіряємо\`, one spec file per criterion, comments as AC edits, the FE↔BE table in ` +
    `### BE contract, design-check rows, \`### Slices\`). scenarios-lint.sh prints every overrun at the gate.\n` : '') +
  (A.hot ? `\nFiles origin/dev changed that main lacks (freshness.sh hot) — intersect with your file list, ` +
    `each hit goes into ### Risks with the dev-side change named:\n${A.hot}\n` : '') +
  (S_LANE
    ? `\nS-lane: NO critic checks this plan after you — check every criterion's rules, boundaries, viewers ` +
      `and BE premises yourself before you return it. Write the plan in Ukrainian, its skeleton English, as your Output section says `
    : `\nA Chain-of-Verification critic will check your plan against the ticket after you — every criterion's ` +
      `rules, boundaries, viewers and BE premises. Write the plan in Ukrainian, its skeleton English, as your Output section says `) +
  `(no « — » inside a scenario title). Return the WHOLE plan as markdown.`,
  { label: 'plan:planner', phase: 'Plan', agentType: 'planner', ...PLANNER_OPTS },
)
if (!planText) throw new Error('plan-panel: the planner returned nothing')
const plan1 = planText.includes('## Plan:') ? planText.slice(planText.indexOf('## Plan:')) : planText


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
// plan-panel's verdict + lines: the gate's disputes and gaps, without the plan text (wf-result.sh `save plan` writes
// plan.md · scenarios.md · plan-critic.md from the saved result — /dev-plan § 2)
const finish = r => {
  const ds = r.disputes || []
  const lines = [
    ...ds.slice(0, 6).map((d, i) => `dispute ${i + 1}: [${d.ac || '—'} · ${d.kind || '—'}] ${String(d.question || d.summary || '').slice(0, 160)}`),
    ds.length > 6 ? `… ${ds.length - 6} more dispute(s) in the file` : '',
    (r.coverageGaps || []).length ? `coverageGaps: ${r.coverageGaps.length}` : '',
    (r.unanswered || []).length ? `unanswered: ${r.unanswered.length}` : '',
    `fixedByRevise: ${(r.fixedByRevise || []).length} · advisory: ${(r.advisory || []).length}`,
  ]
  return shortReturn(WS, KEY, 'plan', r, `PLAN: ${ds.length} dispute(s) · ${r.lane === 'S' ? 'S-lane, no critic' : r.revised ? 'revised once' : 'first draft'}`, lines)
}

// ── S-lane: the plan goes to the gate unchecked, and says so ──────────────────
if (S_LANE) {
  log('S-lane: no Critique, no Revise — the plan goes to the gate as the planner wrote it.')
  return await finish({
    plan: plan1, revised: false, lane: 'S', disputes: [], fixedByRevise: [],
    advisory: [], premises: [], coverageGaps: [], unanswered: [],
    map: map || null, unitMap: unitMap || null, e2eMap: e2eMap || null, specMap: specMap || null,
    markdown: `## Plan critic — not run (S-lane)\n\nThe ticket met /dev-plan's S-lane bar, so the plan went to ` +
      `the gate without the Chain-of-Verification critic.\n`,
  })
}

// ── Critique ────────────────────────────────────────────────────────────────
// The critics get the same facts the planner had, so the premise prover starts from the BE contract and the
// test maps instead of re-reading them (it was the critique's long pole: 5.5 of its 5.5 min on 7793).
const factsForCritic =
  `\n\n--- Facts the panel gathered before the plan (independent readers; verify a claim against them ` +
  `first, read the code only where they do not settle it) ---\nBE contract on origin/dev:\n${beContract || '(none)'}\n\n` +
  `Living spec (deployed truth):\n${specMap || '(none)'}\n\nUnit tests near the code:\n${unitMap || '(none)'}\n\n` +
  `E2E tests that reach the code:\n${e2eMap || '(none)'}`
const questions = await questionsP
if (!questions || !(questions.criteria || []).length) {
  throw new Error('plan-panel: the questions reader returned nothing — the plan is UNCHECKED, not clean')
}
const crit = await critique(questions,
  `The plan (scenarios + Spec map are the region between <!-- scenarios.md --> delimiters):\n\n${plan1}${factsForCritic}`)

// ── Revise ──────────────────────────────────────────────────────────────────
let revised = null
if (crit.plannerGaps.length) {
  phase('Revise')
  revised = await agent(
    `${A.plannerPrompt}\n\nYou already wrote the plan below. An independent Chain-of-Verification critic ` +
    `checked it against the ticket and found the gaps listed after it. Fix EVERY one in the plan (a ` +
    `scenario, a Spec-map row, a step) — or, where you are sure the critic is wrong, leave the plan and ` +
    `add one ### Open questions item naming the gap, the critic's side and yours (the person decides it: ` +
    `### Decisions are never asked, so a rejected gap there would pass unseen). A gap marked «already decided» ` +
    `is never rejected. A refuted premise: correct the plan to the fact in its ` +
    `evidence; only a real choice the corrected fact leaves open — one the ticket, Slack and the person's earlier ` +
    `answers do not settle — becomes an ### Open questions item. A gap marked «already decided»: plan it as that ` +
    `source says, no question. Do NOT touch what the gaps do not name. ` +
    `Return the WHOLE revised plan as markdown.\n\n--- your plan ---\n${plan1}\n\n--- gaps ---\n` +
    crit.plannerGaps.map((g, i) => `${i + 1}. [${g.ac} · ${g.kind}] ${g.summary}\n   evidence: ${g.evidence}` +
      (g.fix ? `\n   fix: ${g.fix}` : '')).join('\n'),
    { label: 'revise:planner', phase: 'Revise', agentType: 'planner', ...PLANNER_OPTS },
  )
  // The planner sometimes prefaces the plan with a line to the critic («The critic is right. …») — only
  // the plan itself goes to plan.md.
  if (revised && revised.includes('## Plan:')) revised = revised.slice(revised.indexOf('## Plan:'))
  if (!revised) log('⚠ the revise pass died — the first plan stands, its planner gaps go to the gate')
} else {
  log('No planner-owned blocking gap — Revise does not run.')
}

// ── Synthesize ──────────────────────────────────────────────────────────────
// Every person-owned blocking gap is asked, 4 per call (dev-plan § gate): «see plan-critic.md» asked none of them (L-070).
// a dispute's text is its question; a planner gap (the revise died) may have only a summary
const disputes = crit.personGaps.concat(revised ? [] : crit.plannerGaps)
  .map(g => ({ ...g, question: g.question || `${g.summary} — що робимо?` }))

return await finish({
  plan: revised || plan1,
  revised: Boolean(revised),
  disputes,
  fixedByRevise: revised ? crit.plannerGaps : [],
  advisory: crit.advisory,
  premises: crit.premises,
  coverageGaps: crit.coverageGaps,
  unanswered: crit.unanswered,
  map: map || null,            // /dev-plan saves it as plan.md's ### Index
  unitMap: unitMap || null,    // → the Brief's ### Тести поруч (spec-author, implementer)
  e2eMap: e2eMap || null,      // → the Brief's ### Тести поруч (verify)
  specMap: specMap || null,    // the living-spec requirements the plan stands on
  markdown: crit.markdown.replace('### 🔴 Planner-owned blocking', revised
    ? '### 🟢 Planner-owned blocking — fixed in the revise pass'
    : '### 🔴 Planner-owned blocking'),
})
