export const meta = {
  name: 'research-panel',
  description: 'Judge a fetched ticket: jira-slack, jira-captions and jira-related always, plus jira-ticket unless the ticket is unchanged and judged - returns the digest and each agent\'s short report for the research report',
  whenToUse: 'Step 1 (Research) of the /dev-* flow, Pass B, launched by /dev-research after its Pass A Bash call. jira-ticket saves the digest itself; the main loop writes the overall verdict and the report.',
  phases: [
    { title: 'Judge', detail: 'jira-slack (every run) ∥ jira-ticket (unless the fast path) ∥ jira-captions (every run) ∥ jira-related (every run)' },
  ],
}

// args: { key, work: abs .claude/work/<KEY>, parseMode: 'CACHED'|'REJUDGE'|'DELTA'|'FULL'|'UNVERIFIED',
//         contextNew: bool (A2 appended a context note this run),
//         (no `fastPath` arg since 2026-11-05: it was parseMode CACHED + no new context — computed below)
//         (no `captions` arg since 2026-11-05: jira-captions runs every time and stops on its own when nothing is new)
//         returning: '' | 'shipped <date> (PR #<n>)' }
// WHY a workflow (2026-11-04): the spawn conditions were prose the main loop applied by eye, and a dead agent was
// noticed only by the report's `▲ verdict:` line. Here they are code: who runs, and one result object. No retry:
// an agent comes back empty only on a terminal API error, and the report's `▲ verdict:` line already sends
// the main loop back for a missing section. Each agent writes its own sections of research.md itself; the raw
// ticket, the images and the Slack messages stay in the agents' contexts.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
if (!A.key || !A.work) throw new Error('research-panel: key and work are required')
const KEY = A.key
// the fast path: the ticket did not move, its judgment is on disk, the person added nothing → jira-ticket has no work
const fastPath = A.parseMode === 'CACHED' && !A.contextNew

const jobs = [
  ['jira-slack', `Ticket ${KEY}. Work dir: ${A.work}.` +
    (A.returning ? ` Returning: ${A.returning} — keep hits after that date that describe wrong behavior.` : '')],
]
if (!fastPath) {
  jobs.push(['jira-ticket',
    `Ticket ${KEY}. Work dir: ${A.work}.\nparse-mode: ${A.parseMode || 'FULL'}\n` +
    `context: ${A.contextNew ? 'NEW note appended this run' : 'none new'}\n` +
    'related: jira-related judges it (do not write `related` / `related:<KEY>`)\n' +
    (A.returning ? `returning: yes — ${A.returning}\n` : '') +
    'Save the ≤25-line digest with research-write.sh <KEY> digest, then return it as your final text.'])
}
// both run every time and stop on their own first call when there is nothing new (2026-11-05: no flags to pass)
jobs.push(['jira-captions', `Ticket ${KEY}. Work dir: ${A.work}.`])
jobs.push(['jira-related', `Ticket ${KEY}. Work dir: ${A.work}.\nparse-mode: ${A.parseMode || 'FULL'}`])

phase('Judge')
log(`agents: ${jobs.map(j => j[0]).join(' ∥ ')}${fastPath ? ' (fast path: no jira-ticket)' : ''}`)
const results = await parallel(jobs.map(([type, prompt]) => () =>
  agent(prompt, { label: type, phase: 'Judge', agentType: type })))

const out = {}
const problems = []
jobs.forEach(([type], i) => {
  const r = results[i]
  if (!r) { out[type] = null; problems.push(`🔴 ${type} — returned nothing`); return }
  out[type] = String(r).trim()
})
if (!fastPath && !out['jira-ticket']) problems.push('🔴 no digest — jira-ticket failed; the report cannot be built from this run')

return {
  verdict: `RESEARCH-PANEL: ${problems.length ? 'PARTIAL' : 'OK'} · ${jobs.length} agent(s)`,
  fastPath,
  digest: fastPath ? null : out['jira-ticket'],
  slack: out['jira-slack'],
  captions: out['jira-captions'],
  related: out['jira-related'],
  agents: jobs.length,
  problems,
}
