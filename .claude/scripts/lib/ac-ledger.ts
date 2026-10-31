// ac-ledger.ts — which runtime scenarios a verify round must drive and which it carries, decided from
// files, not from memory. Called by ac-ledger.sh; argv: <work dir> <worktree> <tree id> <plan|open|unmapped>
// [--drive <file>] [--carry <file>].
//
// A scenario stays closed while none of the files it depends on changed since the round that judged
// it: its latest verify row (the pane's own parser) gives the state and the round, the round's
// `tree <sha>` gives the code it was judged on, `git diff-tree` that tree → now gives what moved, and
// the spec map's `Files` column gives what the scenario depends on. Re-opened: a scenario with no row,
// one not PASS / 🟤 last time, one whose files moved; every runtime scenario when a changed file is
// in no scenario's Files (the map does not know what it touches). `open` writes the round's carried
// rows itself, under the scenario's own name — the hand-built checklist named rows `A1`, `B gaps`
// (ISTL-7707 rounds 4–5) and 35 criteria lost their verdict.
import { appendFileSync, existsSync, readFileSync } from 'node:fs'
import { ticketFiles } from './ticket-files.ts'
import { execFileSync } from 'node:child_process'
import { matchHow, specMap, verifyRows } from './criteria.ts'
import type { VerifyRow } from './criteria.ts'
import { e2eTest, verifyRound } from './verify-round.ts'
import { basename, resolve } from 'node:path'

const [dir = '', wt = '', tree = '', mode = 'plan', ...opts] = process.argv.slice(2)
const read = (f: string) => { try { return readFileSync(`${dir}/${f}`, 'utf8') } catch { return '' } }
const fail = (why: string): never => { console.log(`REFUSED: ${why}`); process.exit(2) }
const opt = (name: string) => { const i = opts.indexOf(name); return i === -1 ? '' : opts[i + 1] ?? '' }

const scenariosMd = read('scenarios.md')
const verifyMd = read('verify.md')
const map = specMap(scenariosMd)
if (map.length === 0) fail('scenarios.md has no § Spec map rows')

// ── the Files column: globs relative to the FE repo root, `*` = any change ─────────────────────────
const filesOf = (md: string): Map<string, RegExp[]> | null => {
  const at = md.search(/^## Spec map/m)
  const lines = md.slice(at).split('\n').slice(1)
  const cellsOf = (l: string) => l.split(/(?<!\\)\|/).map(c => c.trim())
  const head = lines.find(l => /^\|\s*Requirement/i.test(l))
  if (head === undefined) return null
  const headCells = cellsOf(head)
  const col = headCells.findIndex(c => /^files?$/i.test(c))
  if (col === -1) return null
  // counted from the END: an unescaped `|` inside a backticked command (`grep … | wc -l`) shifts the cells
  // after it, never the ones the trailing columns end on
  const fromEnd = headCells.length - col
  const out = new Map<string, RegExp[]>()
  for (const line of lines) {
    if (/^#{1,2} /.test(line)) break
    const cells = cellsOf(line)
    if (cells.length < headCells.length || !line.startsWith('|') || line === head || /^-+$/.test(cells[1] ?? '')) continue
    const globs = (cells[cells.length - fromEnd] ?? '').replace(/`/g, ' ').split(/[,\s]+/).filter(g => g !== '' && !/^[—–-]+$/.test(g))
    out.set(cells[1] ?? '', globs.map(globRe))
  }
  return out
}
const globRe = (glob: string): RegExp => {
  const g = glob.replace(/^\.\//, '').replace(/\/+$/, '')
  if (g === '*' || g === '**' || /^any$/i.test(g)) return /.*/
  const body = g.replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*\*\/?/g, '\0').replace(/\*/g, '[^/]*').replace(/\?/g, '[^/]').replace(/\0/g, '.*')
  return /[*?]/.test(g) ? new RegExp(`^${body}$`) : new RegExp(`^${body}(?:/.*)?$`)
}
const files = filesOf(scenariosMd)

// the open round as a ledger — verify-flow.js's agents read and write it here (lib/verify-round.ts)
if (['rows', 'record', 'note', 'check', 'close'].includes(mode)) {
  verifyRound(mode, { dir, wt, ws: resolve(dir, '../../..'), tree, map, scenariosMd, opts, fail })
  process.exit(0)
}

// ── rounds: number, tree, verdict ───────────────────────────────────────────────────────────────────
const rounds = verifyMd.split(/^(?=## round \d+)/m).filter(p => p.startsWith('## round ')).map(text => ({
  n: Number(/^## round (\d+)/.exec(text)?.[1] ?? 0),
  tree: /\btree ([0-9a-f]{40})\b/.exec(text.split('\n')[0] ?? '')?.[1] ?? '',
  verdict: /^### Verdict[^:\n]*(?::[ \t]*|[ \t]*\n)(PARTIAL-PASS|PASS|FAIL|PARTIAL)/m.exec(text)?.[1] ?? '',
}))
const last = rounds[rounds.length - 1]

const git = (...args: string[]) => execFileSync('git', ['-C', wt, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
const diffCache = new Map<string, string[] | null>()
// a rebase moves origin/main under a judged round's tree: a file only main changed is not the ticket's
// change and never re-drives a row — keep the files the ticket's own diff (merge-base → tree) touches
let ownDiff: Set<string> | null | undefined
const ownFiles = (): Set<string> | null => {
  if (ownDiff === undefined) {
    try { ownDiff = new Set(git('diff-tree', '-r', '--name-only', git('merge-base', 'origin/main', 'HEAD').trim(), tree).split('\n').filter(f => f !== '')) }
    catch { ownDiff = null }
  }
  return ownDiff
}
// runtime files only: a spec or a note changes no behavior the browser sees
const changedSince = (from: string): string[] | null => {
  if (from === '') return null
  if (!diffCache.has(from)) {
    try {
      git('cat-file', '-e', `${from}^{tree}`)
      const mine = ownFiles()
      // a ticket file then counts too (a fix that reverts it to main's text drops it from today's diff, yet moves
      // it) unless its text then was main's; a file whose only change since is main's own diff is main's (lib/ticket-files.ts)
      let then: Set<string> | null = null
      let mb = ''
      try { mb = git('merge-base', 'origin/main', 'HEAD').trim(); then = new Set(git('diff-tree', '-r', '--name-only', mb, from).split('\n').filter(f => f !== '')) } catch { then = null }
      const tf = ticketFiles(git, mb)
      diffCache.set(from, git('diff-tree', '-r', '--name-only', from, tree).split('\n')
        .filter(f => f !== '' && !/\.spec\.ts$|\.md$/.test(f)
          && (mine === null || ((mine.has(f) || ((then?.has(f) ?? false) && !tf.mainText(from, f))) && !(mb !== '' && tf.mainOnly(from, tree, f))))))
    } catch { diffCache.set(from, null) }
  }
  return diffCache.get(from) ?? null
}

// ── unmapped: the ticket's whole diff (merge-base with origin/main → worktree now) vs every Files glob —
// run at the end of Implement (and when adding the column to an older plan): a file here makes every
// later verify round a full one
if (mode === 'unmapped') {
  if (files === null) fail('the spec map has no Files column')
  let base = ''
  try { base = git('merge-base', 'origin/main', 'HEAD').trim() } catch { fail('no merge-base with origin/main') }
  // the ticket's own work only: first-parent commits since the base + the worktree on top — a merge of
  // another ticket (ISTL-7707 took ISTL-7700 in) brings files no scenario of this one depends on
  let own = new Set<string>()
  try {
    // a re-merged branch (fix round): commits already in origin/dev were mapped and verified by their own
    // round — only what is not in dev yet must be in THIS spec map (ISTL-7793 r2: 10 round-1 files)
    let range = `${base}..HEAD`
    try { git('rev-parse', '-q', '--verify', 'origin/dev'); range = 'origin/dev..HEAD' } catch { /* no dev ref: whole branch */ }
    own = new Set(git('log', '--first-parent', '--no-merges', '--name-only', '--format=', range).split('\n').filter(Boolean))
    for (const f of git('diff-tree', '-r', '--name-only', 'HEAD', tree).split('\n').filter(Boolean)) own.add(f)
  } catch { fail('cannot list the ticket\'s own changes') }
  const all = (changedSince(base) ?? []).filter(f => own.has(f))
  const globs = [...(files?.values() ?? [])].flat()
  const left = all.filter(f => !globs.some(re => re.test(f)))
  console.log(`ac-ledger unmapped · ${all.length} runtime file(s) the ticket itself changed · ${left.length} in no scenario's Files`)
  for (const f of left) console.log(`- ${f}`)
  const empty = map.filter(m => (files?.get(m.name) ?? []).length === 0).map(m => m.name)
  for (const n of empty) console.log(`🟠 empty Files cell: ${n}`)
  console.log(left.length === 0 && empty.length === 0 ? 'READY: every changed file is in some scenario\'s Files' : `NEEDS-DECISION (${left.length} unmapped file(s), ${empty.length} empty cell(s) — add globs to the spec map)`)
  process.exit(0)
}

// ── plan --touched [--since <tree>] [--acs "1 3"] (MICRO_ROUNDS=1, os-rebuild 5.1): the criteria a micro fix touched —
// every map row whose Files cover a runtime file changed since <tree> (default: the last verify round's), or the
// criteria named — and their ★ rows; the micro fix re-runs only those (a unit ★ by `fe-check ac <n>` with
// AC_SPECS_HEADLINE_ONLY=1, a runtime ★ in the full round after the last micro fix). Read-only; the last line is
// `READY: {"since","files","acs","star":[{ac,name,route}]}` for implement-flow's transport.
if (mode === 'plan' && opts.includes('--touched')) {
  const named = opt('--acs').split(/[\s,]+/).map(Number).filter(n => Number.isInteger(n) && n > 0)
  const since = opt('--since') || last?.tree || ''
  let moved: string[] = []
  if (named.length === 0) {
    const m = changedSince(since)
    if (m === null) fail(`--touched: no usable tree to compare with (${since === '' ? 'no verify round and no --since' : since.slice(0, 9)})`)
    moved = m
  }
  const acs = named.length > 0 ? named
    : [...new Set(map.filter(r => (files?.get(r.name) ?? []).length === 0 ? moved.length > 0 : (files?.get(r.name) ?? []).some(re => moved.some(f => re.test(f)))).flatMap(r => r.parents))].sort((a, b) => a - b)
  const star = map.filter(r => r.headline && r.parents.some(n => acs.includes(n))).map(r => ({ ac: r.parents[0], name: r.name, route: r.route }))
  console.log(`ac-ledger touched · since ${since.slice(0, 9) || '—'} · ${moved.length} runtime file(s) moved · AC ${acs.join(' ') || '—'}`)
  for (const s of star) console.log(`★ AC${s.ac} · ${s.route} · ${s.name}`)
  console.log(`READY: ${JSON.stringify({ since, files: moved, acs, star })}`)
  process.exit(0)
}

// ── plan --adjacent <review result json> (MICRO_ROUNDS=1, os-rebuild 5.2): the smoke ring from the code review's
// `blastRadius` [{file, neighbour, why}] — one `[extra] ADJACENT (diff) · <neighbour>` row per unchanged neighbour,
// deduped, at most 6. Never a ★, never a map row: `record` takes an [extra] title as it is and adds it; a FAILED one
// fails the round like any [extra] row. Read-only; the last line is `READY: {"rows":[{title,file,neighbour,why}]}`.
if (mode === 'plan' && opts.includes('--adjacent')) {
  const path = opt('--adjacent')
  if (path === '' || !existsSync(path)) fail(`--adjacent: no file ${path}`)
  let r: { full?: unknown; blastRadius?: { file?: string; neighbour?: string; why?: string }[] } = {}
  try { r = JSON.parse(readFileSync(path, 'utf8')) } catch { fail(`--adjacent: ${path} is not JSON`) }
  const br = ((r.full as typeof r | undefined)?.blastRadius ?? r.blastRadius ?? [])
  const clean = (t: string) => t.replace(/[—–]/g, '-').replace(/\s+/g, ' ').trim()
  const seen = new Set<string>()
  const rows = []
  for (const b of br) {
    const nb = clean(String(b.neighbour ?? ''))
    if (nb === '' || seen.has(nb) || rows.length >= 6) continue
    seen.add(nb)
    rows.push({ title: `[extra] ADJACENT (diff) · ${nb}`, file: clean(String(b.file ?? '')), neighbour: nb, why: clean(String(b.why ?? '')) })
  }
  console.log(`ADJACENT ${rows.length}${br.length > rows.length ? ` (of ${br.length} — deduped, at most 6)` : ''}`)
  for (const x of rows) console.log(`- ${x.title} — smoke · own · ADJACENT (diff): ${x.file} — ${x.why}`)
  console.log(`READY: ${JSON.stringify({ rows })}`)
  process.exit(0)
}

// ── rows the caller forces (--drive / --carry): the map's own names, or the scenario part ─────────────
// Only RUNTIME rows are candidates — verify never drives or carries a unit row. A manual row often repeats
// its criterion's ★ unit title word for word (ISTL-7689: «Support sees which teammate wrote» is both the
// unit headline and its real-browser check), and matching unit rows too made every such title
// «ambiguous» with no way to name it. Two runtime rows still sharing a title are told apart by a route
// prefix: `manual: <title>` · `e2e · <title>` · `check: <title>`. The result is the rows themselves, not
// their names, so forcing one never forces its namesake.
const names = map.map(m => m.name)
const short = (name: string) => name.slice(name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').trim()
const ROUTE_PREFIX = /^(e2e|manual|check)\s*[:·]\s*/i
const rowsOf = (flag: string): Set<(typeof map)[number]> => {
  const path = opt(flag)
  if (path === '') return new Set()
  if (!existsSync(path)) fail(`${flag}: no file ${path}`)
  const out = new Set<(typeof map)[number]>()
  for (const line of readFileSync(path, 'utf8').split('\n').map(l => l.replace(/^[-*]\s+/, '').trim()).filter(Boolean)) {
    const route = ROUTE_PREFIX.exec(line)?.[1]?.toLowerCase()
    const raw = route === undefined ? line : line.replace(ROUTE_PREFIX, '').trim()
    const hit = map.filter(m => m.route !== 'unit' && (route === undefined || m.route === route) && (m.name === raw || short(m.name) === raw))
    if (hit.length !== 1) {
      const why = hit.length === 0
        ? (map.some(m => m.name === raw || short(m.name) === raw) ? 'a unit row only — verify never drives or carries it' : 'not a scenario of the spec map')
        : `ambiguous between ${hit.map(m => m.route).join(' and ')} rows — prefix the route («manual: …», «e2e: …») or use «Requirement · Scenario»`
      fail(`${flag}: «${line}» is ${why}`)
    }
    out.add(hit[0] as (typeof map)[number])
  }
  return out
}
const forceDrive = rowsOf('--drive')
const forceCarry = rowsOf('--carry')

// ── decide ──────────────────────────────────────────────────────────────────────────────────────────
type Pick = { name: string; why: string; route: string; from?: number; note?: string; forced?: boolean }
const drive: Pick[] = []
const carry: Pick[] = []
const skipped: Pick[] = []
const runtime = map.filter(m => m.route !== 'unit')
const unit = map.length - runtime.length
const rows: VerifyRow[] = verifyRows(verifyMd).filter(r => !/^\[extra\]/i.test(r.name.trim()))
const lastTreeChanges = last === undefined ? null : changedSince(last.tree)
const allGlobs = files === null ? [] : [...files.values()].flat()
const unmapped = files === null || lastTreeChanges === null ? [] : lastTreeChanges.filter(f => !allGlobs.some(re => re.test(f)))

let full = ''
if (rounds.length === 0) full = 'first round'
else if (unmapped.length > 0) full = `changed file in no scenario's Files: ${unmapped.slice(0, 3).join(', ')}${unmapped.length > 3 ? ` (+${unmapped.length - 3})` : ''}`

for (const m of runtime) {
  const how = matchHow(m.name, rows, names, m.route)
  const row = how?.row
  const at = row === undefined ? undefined : rounds[row.round ?? -1]
  if (forceDrive.has(m)) { drive.push({ name: m.name, route: m.route, why: 'named by the caller' }); continue }
  if (row === undefined || at === undefined) { drive.push({ name: m.name, route: m.route, why: 'no verify row yet' }); continue }
  // a row found only by its words never becomes a carried row under the exact title: that would turn
  // the pane's ≈ into a ✓ nobody verified (--carry still can, the caller's call)
  if (!how?.exact && row.state === 'pass' && !forceCarry.has(m)) { drive.push({ name: m.name, route: m.route, why: `named loosely in round ${at.n} — verify it under its own title` }); continue }
  if (row.state !== 'pass' && row.state !== 'skipped') { drive.push({ name: m.name, route: m.route, why: `${row.state.toUpperCase()} in round ${at.n}` }); continue }
  // a `verify·e2e` row proven by hand while authoring could not run (e2e.sh doctor ✗, a stopped author) is owed its test:
  // carrying it would leave the criterion without one for good
  const test = m.route === 'e2e' && !m.isTestDeferred && row.state === 'pass' && !forceCarry.has(m) ? e2eTest(m, verifyMd, resolve(dir, '../../..'), basename(dir)) : null
  if (test !== null && test.files.length === 0 && !test.stopped) {
    drive.push({ name: m.name, route: m.route, why: `no test written yet (${m.target || 'no id in Target'}) — drive it and author it` })
    continue
  }
  const done = (forced = false): void => { (row.state === 'pass' ? carry : skipped).push({ name: m.name, route: m.route, why: '', from: at.n, note: row.note, forced }) }
  // a forced carry is marked in its row: ac-status --ship never counts it as proof of the new tree
  if (forceCarry.has(m)) { done(true); continue }
  if (full !== '') { drive.push({ name: m.name, route: m.route, why: 'full round' }); continue }
  const moved = changedSince(at.tree)
  if (moved === null) { drive.push({ name: m.name, route: m.route, why: `round ${at.n} has no usable tree id` }); continue }
  const globs = files?.get(m.name)
  const hits = globs === undefined || globs.length === 0 ? moved : moved.filter(f => globs.some(re => re.test(f)))
  if (hits.length > 0) {
    const what = globs === undefined || globs.length === 0 ? 'no Files cell, any change re-opens it' : 'files changed'
    drive.push({ name: m.name, route: m.route, why: `${what} since round ${at.n}: ${hits.slice(0, 2).join(', ')}${hits.length > 2 ? ` (+${hits.length - 2})` : ''}` })
    continue
  }
  done()
}
// one smoke row on a scoped round: the main flow — the first runtime scenario that drives the app (an e2e or a
// hand check, never a command: the tree puts a criterion's `★ check` first), when the round drives anything
if (full === '' && drive.length > 0) {
  const flow = runtime.find(m => m.route === 'e2e') ?? runtime.find(m => m.route !== 'check') ?? runtime[0]
  const first = carry.findIndex(c => c.name === flow?.name && c.route === flow?.route)
  const smoke = first === -1 ? undefined : carry.splice(first, 1)[0]
  if (smoke !== undefined) drive.push({ name: smoke.name, route: smoke.route, why: 'smoke — the main flow, re-driven every scoped round' })
}

// ── report / open ───────────────────────────────────────────────────────────────────────────────────
const cut = (t: string, n: number) => (t.length <= n ? t : `${t.slice(0, n - 1)}…`)
const prev = last === undefined ? 'no previous round' : `previous: round ${last.n} (${last.verdict || 'no verdict'})${last.tree === '' ? ', no tree id' : ` tree ${last.tree.slice(0, 9)}`}`
console.log(`ac-ledger · tree ${tree.slice(0, 9)} · ${prev}${lastTreeChanges === null ? '' : ` · ${lastTreeChanges.length} runtime file(s) changed since`}`)
console.log(`mode: ${full === '' ? 'scoped' : `full (${full})`}${files === null ? ' · spec map has no Files column — any change re-opens a scenario' : ''}`)
console.log(`DRIVE ${drive.length}`)
for (const d of drive) console.log(`- ${d.name} — ${d.why}`)
console.log(`CARRY ${carry.length}`)
for (const c of carry) console.log(`- ${c.name} — PASS since round ${c.from}${c.forced === true ? ' (by the caller)' : ''}`)
console.log(`SKIPPED ${skipped.length}`)
for (const s of skipped) console.log(`- ${s.name} — 🟤 round ${s.from}: ${cut(s.note ?? '', 90)}`)
console.log(`unit ${unit} — proved by unit specs (fe-check), not driven in verify`)

if (last !== undefined && last.verdict === '') {
  const why = `round ${last.n} has no verdict yet — continue that round (launch verify-flow.js again: it drives only the rows still ⏳), do not open a new one`
  if (mode === 'open') fail(why)
  console.log(`NEEDS-DECISION (${why})`)
  process.exit(0)
}
if (mode !== 'open') {
  console.log(`READY: drive ${drive.length} · carry ${carry.length} · skipped ${skipped.length}`)
  process.exit(0)
}
const shared = (name: string) => runtime.filter(m => m.name === name).length > 1
const n = (last?.n ?? 0) + 1
const block = [
  `${verifyMd === '' || verifyMd.endsWith('\n\n') ? '' : verifyMd.endsWith('\n') ? '\n' : '\n\n'}## round ${n} · ${new Date().toISOString()} · tree ${tree}`,
  `<!-- opened by ac-ledger.sh: drive ${drive.length} · carry ${carry.length} · skipped ${skipped.length} — verdicts are appended below -->`,
  '### Acceptance criteria',
  // two runtime rows sharing a title (a check and its hand twin) are told apart by a `route:` sub-line
  ...drive.flatMap(d => [`- ⏳ ${d.name} — not yet tested`, ...(shared(d.name) ? [`  route: ${d.route}`] : [])]),
  ...carry.flatMap(c => [`- [x] ${c.name} — PASS (carried from round ${c.from} — ${c.forced === true ? 'by the caller' : 'no touched file'})`, ...(shared(c.name) ? [`  route: ${c.route}`] : [])]),
  ...skipped.flatMap(s => [`- 🟤 ${s.name} — SKIPPED (carried from round ${s.from}): ${cut((s.note ?? '').replace(/\n/g, ' '), 200)}`, ...(shared(s.name) ? [`  route: ${s.route}`] : [])]),
  '',
].join('\n')
appendFileSync(`${dir}/verify.md`, block)
console.log(`OPENED: round ${n} in verify.md — drive ${drive.length} · carry ${carry.length} · skipped ${skipped.length}`)

