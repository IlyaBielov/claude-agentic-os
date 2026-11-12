export const meta = {
  name: 'plan-panel',
  description: 'Plan a ticket: the planner and the blind QA-case author (who tries its cases on the serve) in parallel; on M and L two narrow premise readers in parallel (the plan against the code; the cases against the code and against the plan) plus Codex as a second reader of the plan, one point revise by each author and one recheck of what they changed - returns the plan markdown, the cases summary, what is still refuted, the unsettled plan-vs-case mismatches and the open questions for the Plan gate',
  whenToUse: 'Step 2 (Plan) of the /dev-* flow, launched by /dev-plan. The main loop writes plan.md, runs plan-cases-diff.sh (form and coverage) and holds the gate (always shown: it is the understanding check).',
  phases: [
    { title: 'Plan', detail: 'planner (plan + FE↔BE contract by example + readers + states) ∥ qa-cases (test cases from the ticket alone → work/<KEY>/qa-cases.md)' },
    { title: 'Check', detail: 'M and L: critic:plan (contract, readers, every «не міняємо» claim, the source each changed screen reads) ∥ critic:cases (each case against the code + plan ↔ cases by meaning) ∥ critic:plan (codex) — a second model reads the plan and the ticket through codex-run.sh; its refutations and the ticket criteria the plan misses join the planner’s revise, no answer from it is not a gap' },
    { title: 'Revise', detail: 'planner:revise ∥ qa-cases:revise — each author fixes only what its critic refuted; skipped when nothing was refuted' },
    { title: 'Recheck', detail: 'one critic:recheck over what the authors changed — never a loop' },
  ],
}

// args: { key, ws, work: abs work/<KEY>, worktree: abs .worktrees/<KEY>, lane: 'S'|'M'|'L' (a guess; the planner
//         sizes it again), existing: the commits + diff-stat of a continued branch (origin/main..HEAD) or null —
//         the planner has no git, so the main loop tells it what the worktree already carries,
//         note: optional free text from the person (a re-plan's answer),
//         serve / session / logins: the ticket's serve, a browser session for qa-cases (`<KEY>-qa`) and the
//         logins per role — qa-cases rehearses its P1 cases up to the action; absent → no rehearsal,
//         precedents: optional — `claude-db.sh precedent --zone <KEY>` lines (≤ 5): what already broke in this zone,
//         for the planner; returnCases: optional — `… --zone <KEY> --returns --k 3` lines: what QA already returned
//         in this zone, for the QA-case author (lines of the archive, never the plan — it stays blind),
//         codex: false → no Codex reader (the default on M / L is to try; codex-run.sh itself answers SKIP / limit) }
// WHY this shape (2026-11-01): the old panel ran ~16 agents (blind questions → scenarios, scouts, critics) and its
// 58 Gherkin rows only confirmed our own reading. Bugs QA returns come from understanding and the FE↔BE contract;
// the planner writes the contract, the QA cases are written blind to the plan, and the person compares both at
// the gate.
// WHY the critic on M too and over both documents (2026-11-06, rationale/os-2026-11.md § 2): the plan and the cases are two
// proposals for ONE variable (the understanding); each must be checked on the same base (the code) before they are
// merged, and the cases were never checked at all — a wrong expected value went straight to verify at Review.
// WHY two readers, a revise by each author and ONE recheck (2026-11-10, rationale/os-2026-11.md § 4, steps 12–13): one
// reader over the plan and 18 cases gave the cases what attention was left, and a refuted case went to the gate as
// a question the person could not judge. Now each document has its reader, each author fixes only its own refuted
// items (the cases' author still never sees the plan), and one recheck looks at the changed items only. No loop: what
// is still wrong after it is a question at the gate.
// WHY the recheck compares plan ↔ cases when BOTH were revised (2026-11-12, rationale/os-2026-11.md § 8, step 17): the
// two revises run in parallel and blind, the recheck saw each against the code only — after both, nobody checked that
// the plan and a case still expect one thing. Same agent, no new spawn; what it finds is a gate question.
// WHY precedents (2026-11-10, step 21): 4 tickets came back from QA in one zone (search-filters) and nobody looked at
// the earlier returns before the next ticket. `claude-db.sh precedent` finds them by the zone; a lesson is not added to
// an instruction — it is fetched when a ticket touches the same place.
// WHY Codex beside the Claude critic (2026-11-10, rationale/codex.md): on 3 archived plans the two models found
// almost disjoint real refutations (Codex 5 the Claude critic did not give, 0 invented among 7 checked), so it is a
// THIRD reader, not a replacement: its items join `refutedPlan` marked `[codex]`, go through the same single revise
// and the same recheck (which is the check of Codex's items against the code). It reads the plan from a file the
// forwarding agent writes (the plan lives only in this workflow's memory), `--expect-bytes` proves it arrived whole.
// A dead Codex (limit, not logged in, timeout, not JSON, input cut) is NOT a gap — `criticRan` and `dead` count only
// the Claude readers; the verdict says `codex: <status>`.
// WHY the revise may not lose anything: `final = revised` dropped questions silently; a revise that loses a
// criterion, a question or a contradiction is not an improvement, so the old plan stays and the refuted premises
// become its open questions.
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
const REFUTED = { type: 'array', items: { type: 'object', properties: { claim: { type: 'string' }, evidence: { type: 'string' }, where: { type: 'string', description: 'the plan section or the TC id the claim lives in' } }, required: ['claim', 'evidence'] } }
const CRITIC_PLAN_SCHEMA = {
  type: 'object',
  properties: {
    refutedPlan: REFUTED,
    premortem: { type: 'string', description: 'one line «це повернеться від QA, бо …» only with a concrete reason, else empty' },
  },
  required: ['refutedPlan'],
}
const CRITIC_CASES_SCHEMA = {
  type: 'object',
  properties: {
    refutedCases: REFUTED,
    mismatch: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          ac: { type: 'string' }, plan: { type: 'string', description: 'the plan\'s words, quoted' },
          case: { type: 'string', description: 'the TC id and the case\'s words, quoted' },
          side: { type: 'string', enum: ['plan', 'cases', 'unknown'], description: 'which document is wrong by the code or the ticket; unknown = no source decides' },
          evidence: { type: 'string' },
        },
        required: ['ac', 'plan', 'case', 'side', 'evidence'],
      },
    },
  },
  required: ['refutedCases', 'mismatch'],
}
// Codex's answer as the forwarding agent returns it: the JSON codex-run.sh printed + its last line as `status`
const CX_CRITIC_SCHEMA = {
  type: 'object',
  properties: {
    refutedPlan: REFUTED,
    missed: { type: 'array', items: { type: 'object', properties: { criterion: { type: 'string' }, plan: { type: 'string' }, evidence: { type: 'string' } }, required: ['criterion', 'evidence'] } },
    premortem: { type: 'string' },
    status: { type: 'string', description: 'the LAST line codex-run.sh printed, verbatim' },
  },
  required: ['refutedPlan', 'status'],
}
// the byte size of the plan as the Write tool will put it on disk (UTF-8) — codex-run.sh compares it with the file
const utf8 = s => { let n = 0; for (const c of s) { const p = c.codePointAt(0); n += p < 0x80 ? 1 : p < 0x800 ? 2 : p < 0x10000 ? 3 : 4 } return n }
const RECHECK_SCHEMA = { type: 'object', properties: { refutedPlan: REFUTED, refutedCases: REFUTED, mismatch: CRITIC_CASES_SCHEMA.properties.mismatch }, required: ['refutedPlan', 'refutedCases'] }

const plannerPrompt = (extra) =>
  `Plan ticket ${KEY}. Work dir: ${A.work}. The FE worktree (cut from origin/main${A.existing ? ', plus the commits listed below' : ' — the code before this change'}): ${A.worktree}.\n` +
  `Read ${A.work}/research.md first (digest, user-context, analysis, slack-sweep, overall — its cross lines name what the sources disagree on), then every \`note: … gate: …\` line of ${A.work}/state.md, then ${A.work}/ticket.md with every comment; mockups via ${A.work}/attachments/INDEX.md` +
  ` and ${A.work}/design.md when it exists — open the mockup and «before» images it names, not only the captions.\n` +
  (A.existing ? `The branch ALREADY carries these commits (the worktree is not the code before the change — plan the delta, say what is done):\n${A.existing}\n` : '') +
  `A re-plan: when ${A.work}/plan.md already exists, its \`## Критик\` (premises a checker refuted last time), its \`## Open questions\` and the \`gate:\` notes of ${A.work}/state.md are facts for you — never rest a decision on a premise refuted there.\n` +
  (A.note ? `The person said (binding): ${A.note}\n` : '') +
  (A.precedents ? `In this zone this already broke (found by a search over the archive of past tickets — not rules). Use a line only when it is about a screen or a file your plan touches: name it in that step's \`Стани\` line or let it shape the step; ignore the rest:\n${A.precedents}\n` : '') +
  (extra || '') +
  'Return the schema: `markdown` = the plan in your Output format; `openQuestions` and `contradictions` = the same lines as in the plan.'

// qa-cases tries its P1 cases on the serve (the steps up to the action) and looks the accounts up on dev — the main
// loop passes the serve, a browser session of its own and the logins (skills/dev-plan § 1); none → it says so.
const QA_ENV = A.serve
  ? `Serve (the OLD code): ${A.serve}. Browser session: -s=${A.session || KEY + '-qa'}. Logins: ${A.logins || '(none passed — skip the rehearsal)'}.\n`
  : 'No serve was passed — skip the rehearsal and say so in the header.\n'
phase('Plan')
const [plan, cases] = await parallel([
  () => agent(plannerPrompt(), { label: 'planner', phase: 'Plan', agentType: 'planner', schema: PLAN_SCHEMA }),
  () => agent(
    `Write the QA cases for ticket ${KEY} into ${A.work}/qa-cases.md (overwrite it). Work dir: ${A.work}. Lane: ${A.lane || 'M'}. ` +
    (A.note ? `The person said (binding, newer than research): ${A.note}\n` : '') + QA_ENV +
    (A.returnCases ? `QA already returned these in this zone (the archive of past tickets; «готовий кейс» names a file whose section holds a proven case — Read it). Your § Regression cases from returns says what to do with them — at most 3, P2, only for a screen this ticket changes:\n${A.returnCases}\n` : '') +
    `When ${A.work}/verify.md exists (a re-plan), read its last \`## round\` first: a case FAILED (код) there is a bug we are fixing — keep it; a case BLOCKED (дані) or (середовище) needs different data or a mock — say so in its \`Хто:\`.\n` +
    'You do not see any plan — test the ticket. Return `lines` = your return lines, `written` = the file is written.',
    { label: 'qa-cases', phase: 'Plan', agentType: 'qa-cases', schema: CASES_SCHEMA },
  ),
])
if (!plan) throw new Error('plan-panel: the planner returned nothing')

// ── what a revise may not lose: the criteria of § Кроки, the open questions, the contradictions ──
const acsOf = md => new Set((md.match(/^### [^\n]*?\bAC\s?(\d+)/gm) || []).map(h => h.replace(/^### [^\n]*?\bAC\s?(\d+).*$/, '$1')))
const lost = (before, after) => {
  const out = []
  for (const n of acsOf(before.markdown)) if (!acsOf(after.markdown).has(n)) out.push(`AC${n} зник із § Кроки`)
  if (after.openQuestions.length < before.openQuestions.length) out.push(`питань було ${before.openQuestions.length}, стало ${after.openQuestions.length}`)
  if (after.contradictions.length < before.contradictions.length) out.push(`суперечностей було ${before.contradictions.length}, стало ${after.contradictions.length}`)
  return out
}
const withQuestions = (p, lines) => {
  const add = lines.map(l => `- ${l}`).join('\n')
  const md = /^## Open questions/m.test(p.markdown)
    ? p.markdown.replace(/(^## Open questions[^\n]*\n)/m, h => `${h}${add}\n`)   // a function: `$\`` / `$'` in a critic's quote (rxjs `flow$`) are replacement patterns in a string — the plan came back tripled (ISTL-7962)
    : p.markdown.trimEnd() + `\n\n## Open questions\n${add}\n`
  return { ...p, markdown: md, openQuestions: [...p.openQuestions, ...lines] }
}

let final = plan
let criticRan = false
let reviseNote = null
let refutedPlan = []      // everything the plan reader refuted (facts for `## Критик`, a re-plan reads them)
let refutedCases = []     // case expectations STILL refuted after the cases' revise — the gate asks them
let mismatches = []       // plan ↔ case disagreements nobody could settle — the gate asks them
let premortem = ''
let codex = 'off'         // what Codex answered: `<n> refuted` | codex-run.sh's last line | `no answer` | `off`
let codexItems = null     // how many items its answer carried as it reached this workflow (codex-run.sh `check` compares)
let casesLines = cases ? cases.lines : null
let fixedCases = 0
const lane = plan.lane || A.lane || 'M'
const refLine = r => `- ${r.where ? r.where + ': ' : ''}${r.claim} — ${r.evidence}`
const misText = m => `${m.ac}: план — «${m.plan}»; кейс — «${m.case}» (${m.evidence})`
if (lane !== 'S') {
  phase('Check')
  const base = `Ticket ${KEY}, work dir ${A.work}, FE worktree ${A.worktree}, lane ${lane}.\n` +
    (A.existing ? `The branch already carries these commits — the worktree is NOT the code before the change:\n${A.existing}\n` : '')
  const planBlock = `The plan:\n----- PLAN -----\n${plan.markdown}\n----- END -----\n`
  const haveCases = !!(cases && cases.written)
  // ── two narrow readers in parallel (2026-11-10): one over the plan, one over the cases and plan ↔ cases ──
  const useCodex = A.codex !== false
  const [cp, cc, cx] = await parallel([
    () => agent(
      'Mode: premises-plan. ' + base + planBlock +
      'Prove or refute against the code (FE worktree, BE on origin/dev): every row of the plan\'s § Контракт FE↔BE (the example request, the example response, the error and the empty case, what the BE does with each field), ' +
      'every row of § Хто ще це використовує (grep for readers the table missed — a missed reader is a refuted «повний список»), ' +
      'every claim of § Розуміння and § Кроки that nothing changes («не міняємо», «не чіпаємо», «без змін», «уже працює», «no guard») — walk that path as the code will be after the steps, ' +
      'for every step that changes what a screen shows — that the source it edits is the one that screen reads' +
      (lane === 'L' ? ', every claim under § Рішення and § Open questions' : '') + '. ' +
      'Return `refutedPlan` (`where` = the section or the row), only what the code refutes; `premortem` only with a concrete reason.',
      { label: 'critic:plan', phase: 'Check', agentType: 'plan-critic', schema: CRITIC_PLAN_SCHEMA },
    ),
    () => haveCases ? agent(
      'Mode: premises-cases. ' + base + `The QA cases are on disk: ${A.work}/qa-cases.md (written blind to the plan — read them).\n` + planBlock +
      'Prove or refute against the code every case\'s `Запит:` (the fields and values it expects to go), `БД:` (the collection and field it expects written) and the cleanup its `Запис:` names; ' +
      'then put the plan beside the cases criterion by criterion: where they expect DIFFERENT things of one action (a text, a request field or value, the result of a state) return a `mismatch` with both quotes, the side the code or the ticket proves wrong (`plan` | `cases` | `unknown`) and the evidence. ' +
      'Return `refutedCases` (`where` = the TC id) and `mismatch`; empty lists are a valid answer.',
      { label: 'critic:cases', phase: 'Check', agentType: 'plan-critic', schema: CRITIC_CASES_SCHEMA },
    ) : Promise.resolve(null),
    // ── Codex, the second reader of the plan: a forwarding agent writes the plan to a file and runs codex-run.sh once ──
    () => useCodex ? agent(
      `Role critic-plan, ticket ${KEY}. Write the INPUT block verbatim to ${A.work}/.round/codex-in/plan.md, then run once:\n` +
      `bash ${A.ws}/.claude/scripts/codex/codex-run.sh ${KEY} critic-plan --input ${A.work}/.round/codex-in/plan.md --expect-bytes ${utf8(plan.markdown)}\n` +
      `----- INPUT -----\n${plan.markdown}\n----- END -----`,
      { label: 'critic:plan (codex)', phase: 'Check', agentType: 'codex-reader', schema: CX_CRITIC_SCHEMA },
    ) : Promise.resolve(null),
  ])
  // a dead Codex is not a gap: the Claude readers alone decide `criticRan` and `dead`
  criticRan = !!(cp || cc)
  const cxOk = !!(cx && /^READY/.test(String(cx.status || '').trim().split('\n').pop()))
  // a refutation with no file:line is not one — it never reaches the revise
  const cxRefuted = cxOk ? (cx.refutedPlan || []).filter(r => /\S+:\d+/.test(r.evidence || '')) : []
  // WHY (2026-11-11, rationale/codex.md): with the plan alone Codex could not see a criterion the
  // plan leaves out — it now reads ticket.md too; a miss counts only with the ticket's own words quoted
  const cxMissed = cxOk ? (cx.missed || []).filter(m => String(m.criterion || '').trim() && String(m.evidence || '').trim())
    .map(m => ({ where: `[codex] пропуск`, claim: `тікет: «${m.criterion}»; план: ${m.plan || 'нічого'}`, evidence: m.evidence })) : []
  if (useCodex) {
    codex = cxOk ? `${cxRefuted.length} refuted · ${cxMissed.length} missed` : cx ? (String(cx.status || '').trim().split('\n').pop() || 'no status').slice(0, 120) : 'no answer'
    if (cxOk) codexItems = (cx.refutedPlan || []).length + (cx.missed || []).length
  }
  // a dead reader is a gap the gate must see, never «0 refuted»
  const dead = [!cp && 'критик плану не відпрацював — план не звірено з кодом', haveCases && !cc && 'критик кейсів не відпрацював — кейси не звірено з кодом і з планом'].filter(Boolean)
  if (dead.length) reviseNote = dead.join(' · ')
  refutedPlan = [...(cp ? cp.refutedPlan : []), ...cxRefuted.map(r => ({ ...r, where: `[codex] ${r.where || ''}`.trim() })), ...cxMissed]
  premortem = [cp && cp.premortem, cxOk && cx.premortem && `[codex] ${cx.premortem}`].filter(Boolean).join('\n')
  const allMis = cc ? cc.mismatch : []
  const planFix = [...refutedPlan.map(refLine), ...allMis.filter(m => m.side === 'plan').map(m => `- ${m.ac}: the plan says «${m.plan}» — wrong: ${m.evidence}`)]
  const caseRefuted = cc ? cc.refutedCases : []
  const caseFix = [...caseRefuted.map(refLine), ...allMis.filter(m => m.side === 'cases').map(m => `- ${m.case} — wrong: ${m.evidence}`)]
  mismatches = allMis.filter(m => m.side === 'unknown').map(misText)

  phase('Revise')
  // ── one point revise by each author, in parallel; the cases' author never sees the plan ──
  const [revised, casesRev] = await parallel([
    () => planFix.length ? agent(
      plannerPrompt(`Your previous plan:\n----- PLAN -----\n${plan.markdown}\n----- END -----\n` +
        'A checker refuted these premises (a `[codex] пропуск` line is a criterion or comment decision of ticket.md the plan leaves out or contradicts — cover it, or name it under § Open questions when it is not the FE\'s) — fix the plan where they matter, keep EVERYTHING else (every criterion of § Кроки, every open question, every contradiction stays):\n' +
        planFix.join('\n') + '\n'),
      { label: 'planner:revise', phase: 'Revise', agentType: 'planner', schema: PLAN_SCHEMA },
    ) : Promise.resolve(null),
    () => caseFix.length ? agent(
      `A revise of the QA cases of ticket ${KEY}: ${A.work}/qa-cases.md. Work dir: ${A.work}. A checker refuted these cases against the code — change ONLY them (Edit; every other line stays as it is), as your § A revise says:\n` +
      caseFix.join('\n') + '\nReturn `lines` = one line per case of the whole file as it is now, `written` = the file is edited.',
      { label: 'qa-cases:revise', phase: 'Revise', agentType: 'qa-cases', schema: CASES_SCHEMA },
    ) : Promise.resolve(null),
  ])
  const planQuestions = l => l.map(t => `спростовано критиком — ${t.replace(/^- /, '')}`)
  let planRevised = false
  if (planFix.length) {
    if (!revised) {
      final = withQuestions(plan, planQuestions(planFix))
      reviseNote = [reviseNote, 'revise повернув нічого — план лишився, спростоване стало питаннями'].filter(Boolean).join(' · ')
    } else {
      const l = lost(plan, revised)
      if (l.length) {
        final = withQuestions(plan, planQuestions(planFix))
        reviseNote = [reviseNote, `revise відхилено (${l.join(' · ')}) — план лишився, спростоване стало питаннями`].filter(Boolean).join(' · ')
      } else { final = revised; planRevised = true }
    }
  }
  const casesRevised = !!(casesRev && casesRev.written)
  if (casesRevised) casesLines = casesRev.lines
  const caseItems = caseRefuted.concat(allMis.filter(m => m.side === 'cases').map(m => ({ where: m.ac, claim: m.case, evidence: m.evidence })))
  if (caseFix.length && !casesRevised) refutedCases = caseRefuted.concat(allMis.filter(m => m.side === 'cases').map(m => ({ where: m.ac, claim: m.case, evidence: m.evidence })))

  // ── ONE recheck over what the authors changed — never a loop; what is still wrong is the gate's question ──
  if (planRevised || casesRevised) {
    phase('Recheck')
    const re = await agent(
      'Mode: recheck. ' + base +
      (planRevised ? `The planner revised the plan after these refutations:\n${planFix.join('\n')}\nThe plan now:\n----- PLAN -----\n${final.markdown}\n----- END -----\n` : '') +
      (casesRevised ? `The cases' author revised ${A.work}/qa-cases.md (read it) after these refutations:\n${caseFix.join('\n')}\n` : '') +
      'Check ONLY these items against the code again (a `[codex] пропуск` item against ' + A.work + '/ticket.md and the plan: covered now, or named under § Open questions?). Return in `refutedPlan` / `refutedCases` only the ones STILL wrong (`where`, `claim` as it reads now, `evidence`); both empty when all are fixed.' +
      (planRevised && casesRevised ? ' Both authors changed their document without seeing the other: for the criteria these items touch, put the plan now beside the cases now — where they expect DIFFERENT things of one action, return a `mismatch` (both quotes, `side`, evidence); none → an empty `mismatch`.' : ''),
      { label: 'critic:recheck', phase: 'Recheck', agentType: 'plan-critic', schema: RECHECK_SCHEMA },
    )
    if (!re) {
      // nothing confirmed the fixes: every refuted item stays a question — none is dropped
      reviseNote = [reviseNote, 'повторна перевірка правок не відбулась — виправлене не підтверджено'].filter(Boolean).join(' · ')
      if (planRevised) final = withQuestions(final, planFix.map(t => `правку не підтверджено — ${t.replace(/^- /, '')}`))
      if (casesRevised) refutedCases = caseItems
    } else {
      if (planRevised && re.refutedPlan.length) final = withQuestions(final, re.refutedPlan.map(r => `спростовано критиком і після правки — ${r.claim} (${r.evidence})`))
      if (casesRevised) { refutedCases = re.refutedCases; fixedCases = Math.max(0, caseFix.length - re.refutedCases.length) }
      // both authors revised blind to each other: a NEW plan ↔ case disagreement is the gate's question — no 2nd revise
      if (planRevised && casesRevised) mismatches = mismatches.concat((re.mismatch || []).map(misText))
    }
  }
}

return {
  verdict: `PLAN: lane ${final.lane} · ${final.openQuestions.length} open question(s) · ${final.contradictions.length} contradiction(s)` +
    (lane !== 'S' ? ` · critic: ${refutedPlan.length} plan refuted · ${fixedCases} case(s) fixed · ${refutedCases.length} case(s) still refuted · ${mismatches.length} unsettled${criticRan ? '' : ' · NO critic returned'} · codex: ${codex}` : ' · no critic (lane S)'),
  lane: final.lane,
  markdown: final.markdown,
  openQuestions: final.openQuestions,
  contradictions: final.contradictions,
  cases: casesLines || ['🟠 qa-cases returned nothing — no QA cases written'],
  casesWritten: !!(cases && cases.written),
  refuted: refutedPlan,
  refutedCases,
  mismatches,
  fixedCases,
  premortem,
  codex,
  codexItems,
  criticRan,
  reviseNote,
}
