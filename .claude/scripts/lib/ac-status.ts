// ac-status.ts — the ticket's acceptance criteria as the /dev-hud pane computes them, for a gate.
// Imports the pane's own parser, so the verify / plan gate and the pane can never disagree.
// Called by ac-status.sh; argv: <work dir> [--json | --ship].
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { basename, join } from 'node:path'
import { tmpdir } from 'node:os'
import { acLint, acRuns, criteria, globRe, lastVerdict, matchHow, signOf, verifyRows } from '../../skills/dev-hud/hooks/criteria.ts'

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
// --ship (ship-preflight.sh): every criterion this round proves has a ★ that RAN and PASSED on the tree being
// shipped — the tick above may rest on a word match, a round verdict, a unit run on an older tree or a
// carried row; none of those is proof of the code in the commit. Nothing is printed but the gaps.
if (flag === '--ship') {
  // a map written before headline tests holds nobody to them (acLint's own rule)
  if (!computed.parsed.map.some(r => r.headline)) { console.log('SKIP: the spec map marks no ★ — nothing to tie to the shipped tree'); process.exit(0) }
  const gaps: string[] = []
  const short = (t: string) => (t.length <= 70 ? t : `${t.slice(0, 69)}…`)
  if (treeNow === null) gaps.push('worktree tree unknown — nothing can be tied to the shipped code')
  const runs = acRuns(acRunsMd)
  const vRows = verifyRows(docs.verify).filter(r => !/^\[extra\]/i.test(r.name.trim()))
  const names = computed.parsed.map.map(r => r.name)
  const vRounds = docs.verify.split(/^(?=## round \d+)/m).filter(p => p.startsWith('## round '))
  const roundHead = (i: number | undefined) => (vRounds[i ?? -1] ?? '').split('\n')[0] ?? ''
  const roundTree = (i: number | undefined) => /· tree ([0-9a-f]{40})\b/.exec(roundHead(i))?.[1] ?? null
  const roundIso = (i: number | undefined) => /^## round \d+ · (\S+)/.exec(roundHead(i))?.[1] ?? ''
  // the ticket's own files: a rebase onto origin/main moves the tree with main's files — those are not the
  // ticket's change (CI and the gate's cold suite judge them); a ticket file that moved since the ★ ran is
  const base = (() => { try { return git('merge-base', 'HEAD', 'origin/main').trim() } catch { return '' } })()
  const ownFiles = (() => { try { return base === '' || treeNow === null ? null : new Set(git('diff-tree', '-r', '--name-only', base, treeNow).split('\n').filter(Boolean)) } catch { return null } })()
  let foreign = 0
  // a ticket file origin/main also changed, under a branch rebased after the ★ ran: the rebase may be the only
  // change. No base is recorded next to the round's tree, so the hunks cannot be told apart — said, still a gap.
  // Rebased after = a ticket commit authored before the round but committed after it.
  const ticketCommits = (() => { try { return base === '' ? [] : git('log', '--format=%at %ct', `${base}..HEAD`).split('\n').filter(Boolean).map(l => l.split(' ').map(Number) as [number, number]) } catch { return [] } })()
  const firstAuthored = ticketCommits.reduce((m, [at]) => Math.min(m, at), Infinity)
  const viaRebase = (f: string, since: string) => {
    const t0 = Date.parse(since) / 1000
    if (base === '' || Number.isNaN(t0) || !ticketCommits.some(([at, ct]) => at < t0 && ct > t0)) return false
    try { return git('log', '-1', '--format=%H', `--since=${Math.floor(firstAuthored)}`, base, '--', f).trim() !== '' } catch { return false }
  }
  // null = the ★ ran on this code · else why it did not. `globs` (an e2e / check row's Files cell) narrows
  // the moved files exactly as ac-ledger does: runtime files only (no spec, no note), the row's globs, or any
  // runtime file when the cell is empty
  const drift = (tree: string, globs?: string[], since = ''): string | null => {
    if (treeNow === null || tree === treeNow) return null
    let changed: string[]
    try { git('cat-file', '-e', `${tree}^{tree}`); changed = git('diff-tree', '-r', '--name-only', tree, treeNow).split('\n').filter(Boolean) }
    catch { return `ran on tree ${tree.slice(0, 9)}, which this worktree no longer has` }
    if (globs !== undefined) {
      changed = changed.filter(f => !/\.spec\.ts$|\.md$/.test(f))
      if (globs.length > 0) { const res = globs.map(globRe); changed = changed.filter(f => res.some(re => re.test(f))) }
    }
    const own = ownFiles === null ? changed : changed.filter(f => ownFiles.has(f))
    if (own.length === 0) { foreign = Math.max(foreign, changed.length); return null }
    const shared = own.filter(f => viaRebase(f, since))
    return `${own.length} ticket file(s) changed since it ran on ${tree.slice(0, 9)}: ${own.slice(0, 3).join(', ')}${own.length > 3 ? ', …' : ''}${shared.length > 0 ? ` (${shared.length} shared with a rebase — origin/main changed ${shared.length === own.length ? 'each' : 'some'} too)` : ''}`
  }
  // the ids e2e.sh skips (first token per line, `#` comments) — a skipped test proves nothing. An id in the
  // map may name a family (`new UI-LEADFEED-PERF`) whose tests are `…-PERF-01`: a prefix match counts
  const knownRed = read('e2e-known-red.txt').split('\n').map(l => l.trim()).filter(l => l !== '' && !l.startsWith('#')).map(l => l.split(/\s+/)[0] ?? '')
  const ID = /\bUI-[A-Z0-9_]+(?:-[A-Z0-9_]+)*/g
  const redOf = (text: string) => [...text.matchAll(ID)].map(m => m[0]).find(id => knownRed.some(k => k === id || k.startsWith(`${id}-`)))
  // the row's own line in round i: the LAST line naming it (a round lists `⏳ name` first, its verdict below)
  const rowLine = (i: number | undefined, name: string) => (vRounds[i ?? -1] ?? '').split('\n').filter(l => l.includes(name)).pop() ?? ''
  // a carried row stands on the round it was carried from: follow `carried from round k` back to the row
  // that was actually driven (a forced carry — `by the caller` — proves nothing about this tree)
  const origin = (i: number | undefined, name: string): { line: string; forced: boolean } => {
    let line = rowLine(i, name)
    for (let hops = 0; hops < 20; hops++) {
      if (/carried[^)]*by the caller/i.test(line)) return { line, forced: true }
      const k = /carried from round (\d+)/i.exec(line)?.[1]
      if (k === undefined) break
      const at = vRounds.findIndex(r => r.startsWith(`## round ${k} `) || r.startsWith(`## round ${k}\n`))
      if (at === -1) break
      line = rowLine(at, name)
    }
    return { line, forced: false }
  }
  for (const a of treeNow === null ? [] : items) {
    if (a.state === 'deferred' || (a.fate !== 'round' && a.fate !== '')) continue
    const head = a.scenarios.find(s => s.headline === true)
    const ac = `AC${a.n}`
    if (head === undefined) { gaps.push(`${ac} — no valid ★ in the spec map`); continue }
    if (head.route === 'unit') {
      const run = runs.get(ac)
      if (run === undefined) gaps.push(`${ac} — ★ unit «${short(head.name)}»: no fe-check run in ac-runs.md`)
      else if (run.state !== 'pass') gaps.push(`${ac} — ★ unit «${short(head.name)}»: last run FAIL`)
      else { const d = drift(run.tree); if (d !== null) gaps.push(`${ac} — ★ unit «${short(head.name)}»: ${d}`) }
      continue
    }
    // e2e / check: a row that names the scenario itself, PASS, driven (or carried) in a round on this tree
    const mapRow = computed.parsed.map.find(r => r.name === head.key)
    const how = matchHow(head.key ?? head.name, vRows, names)
    const label = `${ac} — ★ ${head.route} «${short(head.name)}»`
    if (how === undefined || !how.exact) { gaps.push(`${label}: no verify row names it${how === undefined ? '' : ' verbatim'}`); continue }
    if (how.row.state !== 'pass') { gaps.push(`${label}: verify says ${how.row.state}`); continue }
    const t = roundTree(how.row.round)
    if (t === null) { gaps.push(`${label}: its verify round records no tree`); continue }
    const d = drift(t, mapRow?.files ?? [], roundIso(how.row.round))
    if (d !== null) { gaps.push(`${label}: ${d}`); continue }
    const src = origin(how.row.round, how.row.name)
    if (src.forced) { gaps.push(`${label}: carried by the caller (--carry), never re-driven`); continue }
    if (head.route !== 'e2e') continue
    if (/\bby hand\b|вручну/i.test(src.line) && head.isTestDeferred !== true) { gaps.push(`${label}: PASS by hand — the e2e test never ran`); continue }
    const red = redOf(`${mapRow?.targetCell ?? ''} ${src.line}`)
    if (red !== undefined) gaps.push(`${label}: its test ${red} is in e2e-known-red.txt — skipped, not run`)
  }
  for (const g of gaps) console.log(`🔴 unproven-headline: ${g}`)
  if (foreign > 0) console.log(`🔵 ${foreign} file(s) from origin/main moved under a ★ since it ran (a rebase) — not the ticket's; CI judges them`)
  console.log(gaps.length === 0 ? 'SHIP-READY' : `UNPROVEN=${gaps.length}`)
  process.exit(gaps.length === 0 ? 0 : 1)
}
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
