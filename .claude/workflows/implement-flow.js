export const meta = {
  name: 'implement-flow',
  description: 'Implement a ticket: one implementer writes the code, then the tests the plan names, then fe-check gate (tsc ∥ lint ∥ suite → build) judges the tree; one more implementer pass on a red gate - returns the verdict',
  whenToUse: 'Step 3 (Implement) of the /dev-* flow, launched by /dev-implement (a first round from the plan, or a fix round from fix-list.md). The main loop reads the verdict and chains into /dev-review.',
  phases: [
    { title: 'Build', detail: 'one implementer: code → tests after → fe-check test / fix tsc lint' },
    { title: 'Gate', detail: 'fe-check.sh <KEY> gate — the script is the verdict; red → one more implementer pass with the failing lines, then the gate again' },
  ],
}

// args: { key, ws, worktree: abs, work: abs, fix: [<fix-list items, each with its `  - …` lines>] | null }
// WHY (2026-11-01): the old flow ran RED specs first (0 bugs caught in a week), a fresh implementer per criterion,
// a critic per criterion and epochs — ~20 agents for a ticket. Now: one implementer, tests after code, and the
// verdict is fe-check's, never an agent's word. Writer ≠ certifier holds at Review (reviewer ∥ verify).
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
if (!A.key || !A.ws || !A.worktree || !A.work) throw new Error('implement-flow: key, ws, worktree, work are required')
const KEY = A.key
const FE = `${A.ws}/.claude/scripts/check/fe-check.sh`
const FIX = Array.isArray(A.fix) && A.fix.length ? A.fix : null

const IMPL_SCHEMA = {
  type: 'object',
  properties: {
    files: { type: 'array', items: { type: 'string' } },
    fixed: { type: 'array', items: { type: 'string' } },
    notes: { type: 'array', items: { type: 'string' } },
    stopReason: { type: 'string' },
  },
  required: ['files', 'notes'],
}
const GATE_SCHEMA = {
  type: 'object',
  properties: { result: { type: 'string' }, failing: { type: 'array', items: { type: 'string' } } },
  required: ['result', 'failing'],
}

const base = `Ticket ${KEY}. Worktree: ${A.worktree}. Work dir: ${A.work} (plan.md, qa-cases.md, ticket.md).\n`
const task = FIX
  ? `This is a FIX round. The items are the scope, in order:\n${FIX.join('\n')}\n`
  : 'Build the plan (plan.md § Кроки), then the tests of plan.md § Тести, then the checks your instructions name.\n'

phase('Build')
const impl = [await agent(base + task, { label: 'implementer', phase: 'Build', agentType: 'implementer', schema: IMPL_SCHEMA })]
if (!impl[0]) return { verdict: 'IMPLEMENT: STOPPED', lines: ['the implementer returned nothing'], files: [] }
if (impl[0].stopReason) return { verdict: 'IMPLEMENT: STOPPED', lines: [`stopped: ${impl[0].stopReason}`, ...impl[0].notes.slice(0, 4)], files: impl[0].files }

const gate = () => agent(
  `Transport only — no judgement, no edits. Run \`bash ${FE} ${KEY} gate\` as ONE plain Bash call with timeout 600000 ` +
  '(never run_in_background). If its last line is `NEEDS-DECISION (lock: …)` or `RESULT: TIMEOUT`, run it once more. ' +
  'Return `result` = the final last line verbatim, `failing` = every line of the final output that names a failing step, ' +
  'a red spec or an error with its file:line (verbatim, at most 30).',
  { label: 'gate', phase: 'Gate', model: 'haiku', effort: 'low', schema: GATE_SCHEMA },
)

phase('Gate')
let g = await gate()
if (g && !/RESULT: PASS/.test(g.result)) {
  phase('Build')
  const again = await agent(
    base + 'fe-check gate is red on the tree you built. Fix the real errors in the ticket\'s code (never weaken or .skip a spec; ' +
    'a spec the plan\'s change made wrong is rewritten to the new behavior and named in notes):\n' + g.failing.join('\n'),
    { label: 'implementer:gate-fix', phase: 'Build', agentType: 'implementer', schema: IMPL_SCHEMA },
  )
  if (again) impl.push(again)
  phase('Gate')
  g = await gate()
}

const pass = !!(g && /RESULT: PASS/.test(g.result))
const files = [...new Set(impl.flatMap(r => r.files || []))]
return {
  verdict: pass ? 'IMPLEMENT: PASS' : 'IMPLEMENT: GATE-RED',
  gate: g ? g.result : 'the gate transport died',
  failing: g && !pass ? g.failing.slice(0, 15) : [],
  files,
  fixed: impl.flatMap(r => r.fixed || []),
  notes: impl.flatMap(r => r.notes || []).slice(0, 8),
  lines: [
    `gate: ${g ? g.result : 'unknown'}`,
    `${files.length} file(s) · ${impl.length} implementer pass(es)`,
    ...(g && !pass ? g.failing.slice(0, 5) : []),
  ],
}
