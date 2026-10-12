// ac-status.ts — the ticket's acceptance criteria as the /dev-hud pane computes them, for a gate.
// Imports the pane's own parser, so the verify / plan gate and the pane can never disagree.
// Called by ac-status.sh; argv: <work dir> [--json].
import { readFileSync } from 'node:fs'
import { acLint, criteria, lastVerdict } from '../../skills/dev-hud/hooks/criteria.ts'

const [dir = '', flag = ''] = process.argv.slice(2)
const read = (f: string) => { try { return readFileSync(`${dir}/${f}`, 'utf8') } catch { return '' } }
const docs = { ticket: read('ticket.md'), plan: read('plan.md'), scenarios: read('scenarios.md'), verify: read('verify.md'), state: read('state.md') }
const { items, extras, source } = criteria(docs)
const findings = acLint(docs)
if (flag === '--json') {
  console.log(JSON.stringify({ source, items, extras, findings, verdict: lastVerdict(docs.verify) }, null, 1))
  process.exit(findings.length === 0 ? 0 : 1)
}
const MARK: Record<string, string> = { pass: '✓', likely: '≈', fail: '✗', partial: '~', skipped: '–', open: '·', uncovered: '?', deferred: '»' }
const FATE: Record<string, string> = { later: 'пізніше', 'post-release': 'після релізу', every: 'кожен коміт', 'not-fe': 'не FE', already: 'вже так' }
const BASIS: Record<string, string> = { verdict: 'лише вердикт', loose: 'назва не дослівна', specs: 'спеки', criterion: 'за AC' }
const cut = (t: string, n: number) => (t.length <= n ? t : `${t.slice(0, n - 1)}…`)
const inRound = items.filter(a => a.state !== 'deferred')
const done = inRound.filter(a => a.state === 'pass' || a.state === 'skipped').length
const rounds = (docs.verify.match(/^## round \d+/gm) ?? []).length
const likely = inRound.filter(a => a.state === 'likely').length
console.log(`критерії ${done} з ${inRound.length}${likely > 0 ? ` (≈ ${likely} не підтверджено)` : ''}${source === 'plan' ? ' (з plan.md)' : source === 'verify' ? ' (з verify.md)' : ''} · verify: ${lastVerdict(docs.verify) ?? 'ще нема'}${rounds > 0 ? `, раундів ${rounds}` : ''}`)
for (const a of items) {
  const by = a.scenarios.map(s => `${MARK[s.state]}${s.route}${(s.state === 'pass' || s.state === 'likely') && BASIS[s.basis ?? ''] ? `(${BASIS[s.basis ?? '']})` : ''}`).join(' ')
  const tail = FATE[a.fate] ?? (by === '' ? (a.state === 'uncovered' ? 'жоден сценарій' : '') : by)
  console.log(`${MARK[a.state]} AC${String(a.n).padEnd(3)}${cut(a.text, 60).padEnd(61)}${tail}`)
  if (a.note !== '' && (a.state === 'fail' || a.state === 'partial' || a.state === 'skipped')) console.log(`        ↳ ${cut(a.note, 100)}`)
}
for (const x of extras) console.log(`${MARK[x.state]} ${x.origin === 'own' ? '+   ' : '◆   '}${cut(x.name, 60).padEnd(61)}${x.route}${(x.state === 'pass' || x.state === 'likely') && BASIS[x.basis ?? ''] ? `(${BASIS[x.basis ?? '']})` : ''}`)
console.log('---')
for (const f of findings) console.log(`🟠 ${f.kind}: ${f.text}`)
console.log(findings.length === 0 ? 'CLEAN' : `FINDINGS=${findings.length}`)
process.exit(findings.length === 0 ? 0 : 1)
