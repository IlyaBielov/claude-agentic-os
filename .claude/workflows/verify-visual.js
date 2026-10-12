export const meta = {
  name: 'verify-visual',
  description: 'Compare each Figma frame with the live screenshot the verify agent took — one judge per frame, in parallel — and return per-scenario visual verdicts',
  whenToUse: 'Step 6 (Verify) of the /dev-* flow, when the verify agent left ≥2 frames in work/<KEY>/verify-shots/r<N>/frames.json (`visual: workflow`). The verify agent writes the rows; the main loop holds the gate.',
  phases: [
    { title: 'Compare', detail: 'one judge per frame: design PNG vs app screenshot, against the node\'s token table' },
  ],
}

// ── args ────────────────────────────────────────────────────────────────────
// { key:      ticket KEY (labels only),
//   designMd: ABSOLUTE path to work/<KEY>/design.md (the token table of each node lives there),
//   frames:   the verify agent's frames.json array —
//             [{ scenario, node, design: abs PNG, shot: abs PNG, breakpoint: '<name> <w>×<h>', state }] }
//
// WHY A FAN-OUT. A frame comparison is two static images and a token table: no browser, no shared
// state, so judges cannot disturb each other — the one part of Verify that parallelises like the
// review panel. It also keeps the PNGs out of the verify agent's context, where each Read pushed the
// turn-hungriest agent of the system closer to its cap.
const A = typeof args === 'string' ? JSON.parse(args) : (args || {})
const FRAMES = Array.isArray(A.frames) ? A.frames : []
if (!FRAMES.length) {
  throw new Error('verify-visual: `frames` is empty — pass the array from work/<KEY>/verify-shots/r<N>/frames.json')
}
const DESIGN_MD = A.designMd || ''
const KEY = A.key || 'ticket'

const VERDICT_SCHEMA = {
  type: 'object',
  properties: {
    verdict: { type: 'string', enum: ['PASS', 'FAIL', 'UNUSABLE'] },
    deviations: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          what: { type: 'string', description: 'spacing · color · typography · layout · state · missing · extra' },
          where: { type: 'string', description: 'the element, as a user would name it' },
          design: { type: 'string', description: 'the value in the design (px, token name + hex, weight/size)' },
          actual: { type: 'string', description: 'the value in the screenshot' },
        },
        required: ['what', 'where', 'design', 'actual'],
      },
    },
    reason: { type: 'string', description: 'one line: why PASS, or why the screenshot is UNUSABLE' },
  },
  required: ['verdict', 'deviations', 'reason'],
}

const judgePrompt = f =>
  `You judge ONE frame of a Figma-vs-app visual check for ${KEY}. Rules: .claude/rules/figma.md § Verify.\n` +
  `• Design reference: ${f.design}\n` +
  `• App screenshot:  ${f.shot}  (breakpoint ${f.breakpoint}; page state: ${f.state || 'not stated'})\n` +
  (DESIGN_MD ? `• Token table: the "## ${f.node}" section of ${DESIGN_MD} (grep -n '^## ${f.node}' first, read only that section).\n` : '') +
  `Scenario under test: "${f.scenario}".\n\n` +
  `Read both images, then compare spacing, color (against the token table, never eyeballed hex), typography, ` +
  `layout and the visible state. Every real difference is a deviation with the design value and the actual one.\n` +
  `Not deviations: copy and numbers that come from dev data (the mock shows sample content), sub-2px anti-aliasing, ` +
  `browser chrome or scrollbars.\n` +
  `UNUSABLE — not FAIL — when the screenshot cannot be compared: another page or state than the design, a dialog / ` +
  `overlay / login wall over it, a different width, a cropped region. Say what is wrong with it in "reason".\n` +
  `Any deviation → FAIL. Never soften a FAIL into PASS.`

phase('Compare')
const judged = await parallel(FRAMES.map((f, i) => () =>
  agent(judgePrompt(f), {
    label: `compare:${f.node}@${String(f.breakpoint || i).split(' ')[0]}`,
    phase: 'Compare',
    model: 'sonnet',
    effort: 'medium',
    schema: VERDICT_SCHEMA,
  }).then(v => ({ frame: f, v }))))

// ── Synthesize, deterministically ──────────────────────────────────────────
// A dead judge is a coverage gap (UNCHECKED), never a PASS — same invariant as the review panel.
const results = judged.map((r, i) => r && r.v ? r : { frame: FRAMES[i], v: null })
const byScenario = new Map()
for (const r of results) {
  const k = r.frame.scenario
  if (!byScenario.has(k)) byScenario.set(k, [])
  byScenario.get(k).push(r)
}

const rank = { FAIL: 3, UNCHECKED: 2, UNUSABLE: 1, PASS: 0 }
const scenarios = [...byScenario.entries()].map(([scenario, rs]) => {
  const verdicts = rs.map(r => (r.v ? r.v.verdict : 'UNCHECKED'))
  const verdict = verdicts.reduce((a, b) => (rank[b] > rank[a] ? b : a), 'PASS')
  return { scenario, verdict, frames: rs }
})

const frameLine = r => {
  const f = r.frame
  const head = `  - ${f.node} @ ${f.breakpoint}`
  if (!r.v) return `${head} — UNCHECKED: the judge did not return (coverage gap, re-judge it yourself)`
  if (r.v.verdict !== 'FAIL') return `${head} — ${r.v.verdict}: ${r.v.reason}`
  return `${head} — FAIL:\n` + r.v.deviations
    .map(d => `    - ${d.what} · ${d.where}: design ${d.design}, actual ${d.actual}`).join('\n')
}

const markdown =
  `## Visual verdicts (${FRAMES.length} frames · ${scenarios.length} scenarios)\n` +
  scenarios.map(s => `- ${s.verdict} — ${s.scenario}\n${s.frames.map(frameLine).join('\n')}`).join('\n')

return {
  fail: scenarios.filter(s => s.verdict === 'FAIL').length,
  unusable: results.filter(r => r.v && r.v.verdict === 'UNUSABLE').length,
  unchecked: results.filter(r => !r.v).length,
  scenarios: scenarios.map(s => ({ scenario: s.scenario, verdict: s.verdict })),
  markdown,
}
