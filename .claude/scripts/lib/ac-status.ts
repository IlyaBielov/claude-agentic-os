// ac-status.ts — the ticket's acceptance criteria as the /dev-hud pane computes them, for a gate.
// Imports the pane's own parser, so the verify / plan gate and the pane can never disagree.
// Called by ac-status.sh; argv: <work dir> [--json].
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { basename, join } from 'node:path'
import { tmpdir } from 'node:os'
import { acLint, acRuns, criteria, lastVerdict, signOf } from '../../skills/dev-hud/hooks/criteria.ts'

const [dir = '', flag = ''] = process.argv.slice(2)
const read = (f: string) => { try { return readFileSync(`${dir}/${f}`, 'utf8') } catch { return '' } }

// ac-runs.md (fe-check.sh ac / suite) ticks a criterion's unit rows — but only while no runtime file they
// depend on moved since the recorded tree: the worktree's tree id now (lib/ws.sh tree_id, the same
// throwaway-index trick) vs the run's, through git. No worktree (an archived round) → the last run stands.
const wt = join(dir, '..', '..', '..', '.worktrees', basename(dir))
const git = (...args: string[]) => execFileSync('git', ['-C', wt, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
const treeNow = ((): string | null => {
  if (!existsSync(join(wt, '.git'))) return null
  const tmp = mkdtempSync(join(tmpdir(), 'ac-status-'))
  try {
    const env = { ...process.env, GIT_INDEX_FILE: join(tmp, 'index') }
    const run = (...args: string[]) => execFileSync('git', ['-C', wt, ...args], { encoding: 'utf8', env, stdio: ['ignore', 'pipe', 'ignore'] })
    run('read-tree', 'HEAD'); run('add', '-A')
    return run('write-tree').trim()
  } catch { return null } finally { rmSync(tmp, { recursive: true, force: true }) }
})()
const movedCache = new Map<string, string[] | null>()
const moved = (tree: string): string[] | null => {
  if (treeNow === null || tree === '' || tree === '-') return null
  if (tree === treeNow) return []
  if (!movedCache.has(tree)) {
    try { git('cat-file', '-e', `${tree}^{tree}`); movedCache.set(tree, git('diff-tree', '-r', '--name-only', tree, treeNow).split('\n').filter(f => f !== '' && !/\.spec\.ts$|\.md$/.test(f))) }
    catch { movedCache.set(tree, null) }
  }
  return movedCache.get(tree) ?? null
}
const acRunsMd = read('ac-runs.md')
const docs = { ticket: read('ticket.md'), plan: read('plan.md'), scenarios: read('scenarios.md'), verify: read('verify.md'), state: read('state.md'), acRuns: acRunsMd, moved }
const computed = criteria(docs)
const { items, extras, source } = computed
const all = acLint(docs, computed)
// pending = owed by the next verify round (the contract moved past the last one): listed, never counted
const findings = all.filter(f => !f.pending)
const pending = all.filter(f => f.pending)
if (flag === '--json') {
  console.log(JSON.stringify({ source, items, extras, findings, pending, verdict: lastVerdict(docs.verify) }, null, 1))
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
// the per-criterion unit runs (fe-check.sh ac <n> / suite), in the ticket's order: ✓ green on the current files ·
// ≈ green, but a file it depends on moved since · ✗ red · — no run yet
if (acRunsMd !== '') {
  const runs = acRuns(acRunsMd)
  const keys = [...new Set([...items.map(a => `AC${a.n}`), ...runs.keys()])].sort((a, b) => (a === 'own' ? 1 : b === 'own' ? -1 : Number(a.slice(2)) - Number(b.slice(2))))
  // the criterion's unit rows as criteria() judged them from the run (fail · stale → open · pass); `own` from the extras
  const cell = (k: string) => {
    const r = runs.get(k)
    if (r === undefined) return `${k} —`
    const item = items.find(a => `AC${a.n}` === k)
    const rows = (k === 'own' ? extras : [...(item?.scenarios ?? []), ...(item?.children ?? [])]).filter(s => s.route === 'unit' && s.basis !== undefined)
    const mark = r.state === 'fail' || rows.some(s => s.state === 'fail') ? '✗' : rows.some(s => s.state === 'open' && s.note !== '') ? '≈' : '✓'
    return `${k} ${mark} ${r.iso.slice(11, 16)}`
  }
  console.log(`unit за AC (ac-runs.md): ${keys.map(cell).join(' · ')}`)
}
// The ticket's order, each criterion a tree: its headline test (★) on the next line, then the
// sub-criteria that are tests (✎ our reading · + ours · ◆ the person's), the hand checks counted.
const basis = (s: { state: string; basis?: string }) => ((s.state === 'pass' || s.state === 'likely') && BASIS[s.basis ?? ''] ? ` (${BASIS[s.basis ?? '']})` : '')
// the pane's own mark (criteria.ts), '·' for a plain row
const sign = (s: (typeof items)[number]['scenarios'][number]) => signOf(s) || '·'
for (const a of items) {
  const all = a.state === 'deferred' ? [] : [...a.scenarios, ...(a.children ?? [])]
  // a gap is named even when ours stand under it: only the ticket's own rows cover a criterion
  const tail = FATE[a.fate] ?? (a.state === 'uncovered' ? 'жоден сценарій тікета' : '')
  console.log(`${MARK[a.state]} AC${String(a.n).padEnd(3)}${cut(a.title || a.text, 60).padEnd(61)}${tail}`)
  const tests = all.filter(s => s.headline === true || s.route !== 'manual').sort((x, y) => Number(y.headline === true) - Number(x.headline === true))
  for (const s of tests) console.log(`        ${MARK[s.state]} ${sign(s)} ${s.route.padEnd(6)} ${s.target ? `${s.target}  ` : ''}${cut(s.name, 60)}${basis(s)}`)
  const byHand = all.filter(s => s.headline !== true && s.route === 'manual')
  if (byHand.length > 0) console.log(`        вручну ${byHand.length}: ${byHand.map(s => `${MARK[s.state]}${basis(s)}`).join(' ')}`)
  if (a.note !== '' && (a.state === 'fail' || a.state === 'partial' || a.state === 'skipped')) console.log(`        ↳ ${cut(a.note, 100)}`)
}
if (extras.length > 0) console.log('поза AC:')
for (const x of extras) console.log(`${MARK[x.state]} ${x.origin === 'own' ? '+   ' : '◆   '}${cut(x.name, 60).padEnd(61)}${x.route}${basis(x)}`)
console.log('---')
for (const f of findings) console.log(`🟠 ${f.kind}: ${f.text}`)
for (const f of pending) console.log(`🔵 чекає перевірки · ${f.kind}: ${f.text}`)
console.log(findings.length === 0 ? `CLEAN${pending.length > 0 ? ` · чекає перевірки ${pending.length}` : ''}` : `FINDINGS=${findings.length}`)
process.exit(findings.length === 0 ? 0 : 1)
