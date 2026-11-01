export const meta = {
  name: 'plan-panel',
  description: 'Plan a ticket: the planner and the blind QA-case author in parallel; on an L ticket one premise check of the plan and one revise - returns the plan markdown, the cases summary and the open questions for the Plan gate',
  whenToUse: 'Step 2 (Plan) of the /dev-* flow, launched by /dev-plan. The main loop writes plan.md and holds the gate (always shown: it is the understanding check).',
  phases: [
    { title: 'Plan', detail: 'planner (plan + FE↔BE contract) ∥ qa-cases (test cases from the ticket alone → work/<KEY>/qa-cases.md)' },
    { title: 'Check', detail: 'L lane only: plan-critic in premises mode, then one planner revise over refuted premises' },
  ],
}

// args: { key, ws, work: abs work/<KEY>, worktree: abs .worktrees/<KEY>, lane: 'S'|'M'|'L' (a guess; the planner
//         sizes it again), note: optional free text from the person (a re-plan's answer) }
// WHY this shape (2026-11-01): the old panel ran ~16 agents (blind questions → scenarios, scouts, critics) and its
// 58 Gherkin rows only confirmed our own reading. Bugs QA returns come from understanding and the FE↔BE contract;
// the planner writes the contract, the QA cases are written blind to the plan, and the person compares both at
// the gate.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
if (!A.key || !A.ws || !A.work || !A.worktree) throw new Error('plan-panel: key, ws, work, worktree are required')
const KEY = A.key

const PLAN_SCHEMA = {
  type: 'object',
  properties: {
    lane: { type: 'string', enum: ['S', 'M', 'L'] },
    markdown: { type: 'string', description: 'the whole plan in the Output format of agents/planner.md' },
    openQuestions: { type: 'array', items: { type: 'string' } },
    contradictions: { type: 'array', items: { type: 'string' } },
  },
  required: ['lane', 'markdown', 'openQuestions', 'contradictions'],
}
const CASES_SCHEMA = {
  type: 'object',
  properties: { lines: { type: 'array', items: { type: 'string' } }, written: { type: 'boolean' } },
  required: ['lines', 'written'],
}
const CRITIC_SCHEMA = {
  type: 'object',
  properties: {
    refuted: { type: 'array', items: { type: 'object', properties: { claim: { type: 'string' }, evidence: { type: 'string' } }, required: ['claim', 'evidence'] } },
  },
  required: ['refuted'],
}

const plannerPrompt = (extra) =>
  `Plan ticket ${KEY}. Work dir: ${A.work}. The FE worktree (cut from origin/main, the code before this change): ${A.worktree}.\n` +
  `Read ${A.work}/research.md first, then ${A.work}/ticket.md with every comment; mockups via ${A.work}/attachments/INDEX.md` +
  ` and ${A.work}/design.md when it exists.\n` +
  (A.note ? `The person said (binding): ${A.note}\n` : '') +
  (extra || '') +
  'Return the schema: `markdown` = the plan in your Output format; `openQuestions` and `contradictions` = the same lines as in the plan.'

phase('Plan')
const [plan, cases] = await parallel([
  () => agent(plannerPrompt(), { label: 'planner', phase: 'Plan', agentType: 'planner', schema: PLAN_SCHEMA }),
  () => agent(
    `Write the QA cases for ticket ${KEY} into ${A.work}/qa-cases.md (overwrite it). Work dir: ${A.work}. Lane: ${A.lane || 'M'}. ` +
    (A.note ? `The person said (binding, newer than research): ${A.note}\n` : '') +
    'You do not see any plan — test the ticket. Return `lines` = your return lines, `written` = the file is written.',
    { label: 'qa-cases', phase: 'Plan', agentType: 'qa-cases', schema: CASES_SCHEMA },
  ),
])
if (!plan) throw new Error('plan-panel: the planner returned nothing')

let final = plan
let critic = null
if (plan.lane === 'L' || A.lane === 'L') {
  phase('Check')
  critic = await agent(
    `Mode: premises. Ticket ${KEY}, work dir ${A.work}, FE worktree ${A.worktree}. The plan:\n----- PLAN -----\n${plan.markdown}\n----- END -----\n` +
    'Prove or refute every claim the plan rests on about existing code or the BE (its contract table, its Рішення, its Open questions) ' +
    'against the code (`file:line`). Return only the refuted ones.',
    { label: 'plan-critic', phase: 'Check', agentType: 'plan-critic', schema: CRITIC_SCHEMA },
  )
  if (critic && critic.refuted.length) {
    const revised = await agent(
      plannerPrompt(`Your previous plan:\n----- PLAN -----\n${plan.markdown}\n----- END -----\n` +
        `A checker refuted these premises — fix the plan where they matter, keep the rest:\n` +
        critic.refuted.map(r => `- ${r.claim} — ${r.evidence}`).join('\n') + '\n'),
      { label: 'planner:revise', phase: 'Check', agentType: 'planner', schema: PLAN_SCHEMA },
    )
    if (revised) final = revised
  }
}

return {
  verdict: `PLAN: lane ${final.lane} · ${final.openQuestions.length} open question(s) · ${final.contradictions.length} contradiction(s)`,
  lane: final.lane,
  markdown: final.markdown,
  openQuestions: final.openQuestions,
  contradictions: final.contradictions,
  cases: cases ? cases.lines : ['🟠 qa-cases returned nothing — no QA cases written'],
  casesWritten: !!(cases && cases.written),
  refuted: critic ? critic.refuted : [],
}
