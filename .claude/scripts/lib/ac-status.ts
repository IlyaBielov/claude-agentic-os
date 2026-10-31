// ac-status.ts — the ticket's acceptance criteria as lib/criteria.ts computes them, for a gate.
// Imports the pane's own parser, so the verify / plan gate and the pane can never disagree.
// Called by ac-status.sh; argv: <work dir> [--json | --ship | --howto].
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync, writeSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { basename, join } from 'node:path'
import { tmpdir } from 'node:os'
import { ticketFiles } from './ticket-files.ts'
import { acLint, acRuns, criteria, globRe, lastVerdict, matchHow, signOf, verifyRows } from './criteria.ts'

const [dir = '', flag = ''] = process.argv.slice(2)
const read = (f: string) => { try { return readFileSync(`${dir}/${f}`, 'utf8') } catch { return '' } }

// --howto (dev-push Q1 after an auto review, L-061): the last verify round as a hand-test plan for a person —
// per row its name, the role, the pages as links on the ticket's serve, what was checked. A carried row takes
// the detail of the round it was carried from. Writes work/<KEY>/dev-test-plan.md and prints it.
if (flag === '--howto') {
  const key = basename(dir)
  const ports = (() => { try { return readFileSync(join(dir, '..', '..', '..', '.worktrees', '.ports'), 'utf8') } catch { return '' } })()
  const port = new RegExp(`^${key.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}=(\\d+)$`, 'm').exec(ports)?.[1] ?? '<port>'
  const rounds = read('verify.md').split(/^(?=## round \d+)/m).filter(p => p.startsWith('## round '))
  if (rounds.length === 0) { console.log(`REFUSED: no verify round in ${dir}/verify.md`); process.exit(2) }
  type Row = { name: string; mark: string; verdict: string; detail: string; from?: number }
  const rowsOf = (round: string): Map<string, Row> => {
    const out = new Map<string, Row>()
    let on = false
    for (const line of round.split('\n')) {
      if (/^#{2,4} /.test(line)) { on = /^### Acceptance criteria/.test(line); continue }
      const m = on ? /^- (\[x\]|\[ \]|🟤|⏳|🔴|🟠)\s+(.+?) — (.*)$/.exec(line) : null
      if (m === null) continue
      const [, mark, name, rest] = m as unknown as [string, string, string, string]
      // `PASS (р.3, admin :4203): …` · `PASS (e2e: X) — …` · `SKIPPED (…) на частині…`: the verdict word with its brackets, then the detail
      const v = /^([A-Za-zА-Яа-яіїє ]+?)(\s*\((?:[^()]|\([^()]*\))*\))?(?:\s*(?::|;|—)\s*|\s+|$)(.*)$/.exec(rest)
      const verdict = v === null ? rest : `${v[1]}${v[2] ?? ''}`.trim()
      out.set(name.trim(), { name: name.trim(), mark, verdict, detail: v === null ? '' : v[3] })
    }
    return out
  }
  const all = rounds.map(rowsOf)
  const last = all[all.length - 1]
  for (const r of last.values()) {
    const c = /carried from round (\d+)/.exec(r.verdict)
    if (c === null) continue
    // follow the carry chain back to the round that drove the row
    for (let i = Number(c[1]) - 1; i >= 0; i--) {
      const was = all[i]?.get(r.name)
      if (was === undefined) break
      if (!/carried from round/.test(was.verdict)) { r.detail = was.detail; r.from = i + 1; r.verdict = was.verdict; break }
    }
  }
  const ROLE = /\b(company-owner|company-user|wholesaler|admin|guest|subscriber)\b|гість|підписник/gi
  const ROUTE = /(?<![\w.*:/<>-])\/(?!api\/|v\d\/)[a-z][\w-]*(?:\/(?:[\w:-]+|<id>))*/g
  const routesOf = (t: string) => [...new Set((t.match(ROUTE) ?? []).filter(r => !/\.\w{2,4}$/.test(r) && r !== '/dev' && r !== '/tmp'))]
  const cutTo = (t: string, n: number) => (t.length <= n ? t : `${t.slice(0, n - 1)}…`)
  const MARK: Record<string, string> = { '[x]': '🟢', '[ ]': '🔴', '🟤': '🟤', '⏳': '🟡', '🔴': '🔴', '🟠': '🟠' }
  const head = rounds[rounds.length - 1].split('\n')[0]
  const iso = /^## round (\d+) · (\S+)/.exec(head)
  const title = /^title: (.*)$/m.exec(read('research.md'))?.[1] ?? ''
  const withPages: string[] = []
  const without: string[] = []
  let n = 0
  for (const r of last.values()) {
    const text = `${r.verdict} ${r.detail}`
    const roles = [...new Set((text.match(ROLE) ?? []).map(x => x.toLowerCase()))]
    const pages = routesOf(text)
    const from = r.from === undefined ? '' : ` (перевірено в раунді ${r.from})`
    if (pages.length === 0) { without.push(`- ${MARK[r.mark] ?? '·'} ${r.name} — ${cutTo(r.detail || r.verdict, 220)}${from}`); continue }
    withPages.push([
      `### ${++n}. ${MARK[r.mark] ?? '·'} ${r.name}`,
      `- Роль: ${roles.length > 0 ? roles.join(', ') : 'не названа у verify'}`,
      `- Сторінки: ${pages.map(p => `http://localhost:${port}${p}`).join(' · ')}`,
      `- Що перевірено${from}: ${cutTo(r.detail || r.verdict, 400)}`,
      '',
    ].join('\n'))
  }
  const md = [
    `# ${key} · План ручної перевірки`,
    '',
    ...(title === '' ? [] : [`Тікет: ${title}`]),
    `Сервер: http://localhost:${port} · джерело: verify.md, раунд ${iso?.[1] ?? rounds.length} (${(iso?.[2] ?? '').slice(0, 16).replace('T', ' ')}) · вердикт: ${lastVerdict(read('verify.md')) ?? '—'}`,
    '',
    '## Сторінки для перевірки',
    '',
    ...(withPages.length > 0 ? withPages : ['(у рядках verify немає маршрутів)', '']),
    ...(without.length > 0 ? ['## Без сторінки (код, скрипти, збірка)', '', ...without, ''] : []),
  ].join('\n')
  writeFileSync(join(dir, 'dev-test-plan.md'), md)
  console.log(md)
  console.log(`READY: ${join(dir, 'dev-test-plan.md')} — ${n} з ${last.size} рядків зі сторінками`)
  process.exit(0)
}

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
const docs = { ticket: read('ticket.md'), plan: read('plan.md'), scenarios: read('scenarios.md'), verify: read('verify.md'), state: read('state.md'), acRuns: acRunsMd, moved, check: read('check.md'), tree: treeNow }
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
  const planAt = [...(docs.state ?? '').matchAll(/^plan done: (\S+)/gm)].pop()?.[1] ?? ''
  // a map written before headline tests holds nobody to them (acLint's own rule)
  if (!computed.parsed.map.some(r => r.headline)) {
    // only a plan written before the ★ rule (2026-10-15) may ship without one; a newer plan that lost them proves nothing
    if (planAt !== '' && planAt < '2026-10-15') { console.log('SKIP: the spec map marks no ★ (a plan before the ★ rule) — nothing to tie to the shipped tree'); process.exit(0) }
    console.log('🔴 unproven-headline: the spec map marks no ★ — no criterion has a headline test to prove it')
    console.log('UNPROVEN=1'); process.exit(1)
  }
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
  // a file whose text in `tree` is one main's own history had (main moved under the run — a fast-forward, a rebase)
  // is main's; any other text there was the ticket's edit (a later revert to main's text still moved it)
  // and a file whose only change since the run is main's own diff (main and the ticket both edit it) is main's too
  const tf = ticketFiles(git, base)
  const allRes = computed.parsed.map.flatMap(r => r.files).map(globRe)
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
      // a moved file in NO row's Files counts against every row (ac-ledger's rule: the map does not know what it touches)
      if (globs.length > 0) { const res = globs.map(globRe); changed = changed.filter(f => res.some(re => re.test(f)) || !allRes.some(re => re.test(f))) }
    }
    // the ticket's file now OR when the ★ ran: a fix that reverts a file to main's text drops it from today's diff
    const then = (() => { try { return base === '' ? null : new Set(git('diff-tree', '-r', '--name-only', base, tree).split('\n').filter(Boolean)) } catch { return null } })()
    const own = ownFiles === null ? changed : changed.filter(f => (ownFiles.has(f) || ((then?.has(f) ?? false) && !tf.mainText(tree, f))) && !(base !== '' && treeNow !== null && tf.mainOnly(tree, treeNow, f)))
    if (own.length === 0) { foreign = Math.max(foreign, changed.length); return null }
    const shared = own.filter(f => viaRebase(f, since))
    return `${own.length} ticket file(s) changed since it ran on ${tree.slice(0, 9)}: ${own.slice(0, 3).join(', ')}${own.length > 3 ? ', …' : ''}${shared.length > 0 ? ` (${shared.length} shared with a rebase — origin/main changed ${shared.length === own.length ? 'each' : 'some'} too)` : ''}`
  }
  // the ids e2e.sh skips (first token per line, `#` comments) — a skipped test proves nothing. An id in the
  // map may name a family (`new UI-LEADFEED-PERF`) whose tests are `…-PERF-01`: a prefix match counts
  const ledger = read('e2e-runs.tsv').split('\n').filter(l => l.trim() !== '').map(l => { const [id = '', st = '', tree = '', , file = '', e2e = ''] = l.split('\t'); return { id, st, tree, file, e2e } })
  // the e2e code each line's test runs on NOW — the shared support code plus its own spec file (L-036): a line whose
  // id differs (its spec or the support code rewritten after the run) proves nothing; another test's spec never
  // moves it. Hashed by `e2e.sh code-id` (e2e_code_id) — the one implementation, the one e2e-results.py wrote with.
  // Lines from before 2026-10-20 carry the whole-repo id and never match. null = no e2e worktree: the line stands.
  const e2eIds = ((): Map<string, string> | null => {
    const ewt = join(dir, '..', '..', '..', 'e2e-tests', '.worktrees', basename(dir))
    if (!existsSync(join(ewt, '.git'))) return null
    const files = [...new Set(ledger.map(l => l.file).filter(f => f !== ''))]
    if (files.length === 0) return new Map()
    try {
      const out = execFileSync('bash', [join(import.meta.dirname, '..', 'e2e', 'e2e.sh'), 'code-id', ewt, ...files], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
      return new Map(out.split('\n').filter(l => l.includes('\t')).map(l => { const [id = '', f = ''] = l.split('\t'); return [f, id] as [string, string] }))
    } catch { return null }
  })()
  const e2eIdFor = (file: string): string | null => e2eIds === null ? null : e2eIds.get(file) ?? null
  const knownRed = read('e2e-known-red.txt').split('\n').map(l => l.trim()).filter(l => l !== '' && !l.startsWith('#')).map(l => l.split(/\s+/)[0] ?? '')
  const ID = /\b(?:UI|API|INT)-[A-Z0-9_]+(?:-[A-Z0-9_]+)*/g
  const redOf = (text: string) => [...text.matchAll(ID)].map(m => m[0]).find(id => knownRed.some(k => k === id || k.startsWith(`${id}-`)))
  // the row's own line in round i: the LAST line naming it (a round lists `⏳ name` first, its verdict below)
  // — the name itself, then its verdict or the line's end: «Works» never borrows «Works offline»'s line
  const namesRow = (l: string, name: string) => { const i = l.indexOf(name); return i !== -1 && /^\s*(?:—|–|:|\(|$)/.test(l.slice(i + name.length)) }
  // two map rows sharing a title (a check and its hand twin) are told apart by the `  route:` sub-line under each
  const rowLine = (i: number | undefined, name: string, route?: string) => {
    const ls = (vRounds[i ?? -1] ?? '').split('\n')
    const routeAt = (j: number) => { for (let x = j + 1; x < ls.length && /^\s+\S/.test(ls[x] ?? ''); x++) { const r = /^\s+route:\s*(\w+)\s*$/.exec(ls[x] ?? '')?.[1]; if (r !== undefined) return r } return '' }
    const hits = ls.map((l, j) => ({ l, r: routeAt(j) })).filter(h => namesRow(h.l, name))
    const mine = route === undefined ? hits : hits.filter(h => h.r === '' || h.r === route)
    return (mine.filter(h => h.r === route).pop() ?? mine.pop())?.l ?? ''
  }
  // a carried row stands on the round it was carried from: follow `carried from round k` back to the row
  // that was actually driven (a forced carry — `by the caller` — proves nothing about this tree)
  const origin = (i: number | undefined, name: string, route?: string): { line: string; forced: boolean } => {
    let line = rowLine(i, name, route)
    for (let hops = 0; hops < 20; hops++) {
      if (/carried[^)]*by the caller/i.test(line)) return { line, forced: true }
      const k = /carried from round (\d+)/i.exec(line)?.[1]
      if (k === undefined) break
      const at = vRounds.findIndex(r => r.startsWith(`## round ${k} `) || r.startsWith(`## round ${k}\n`))
      if (at === -1) break
      line = rowLine(at, name, route)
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
    const mapRow = computed.parsed.map.find(r => r.name === head.key && r.route === head.route) ?? computed.parsed.map.find(r => r.name === head.key)
    const how = matchHow(head.key ?? head.name, vRows, names, head.route)
    const label = `${ac} — ★ ${head.route} «${short(head.name)}»`
    if (how === undefined || !how.exact) { gaps.push(`${label}: no verify row names it${how === undefined ? '' : ' verbatim'}`); continue }
    if (how.row.state !== 'pass') { gaps.push(`${label}: verify says ${how.row.state}`); continue }
    const t = roundTree(how.row.round)
    if (t === null) { gaps.push(`${label}: its verify round records no tree`); continue }
    const d = drift(t, mapRow?.files ?? [], roundIso(how.row.round))
    if (d !== null) { gaps.push(`${label}: ${d}`); continue }
    const src = origin(how.row.round, how.row.name, head.route)
    if (src.forced) { gaps.push(`${label}: carried by the caller (--carry), never re-driven`); continue }
    if (head.route !== 'e2e') continue
    // plans from 2026-10-18 on: positive proof — the row names the test (`PASS (e2e: <id>)`) and e2e.sh's own ledger
    // has that id green on this code. An older plan keeps its rule: any PASS row not driven by hand.
    const strict = planAt >= '2026-10-18'
    if (!strict) {
      if (/\bby hand\b|вручну/i.test(src.line) && head.isTestDeferred !== true) { gaps.push(`${label}: PASS by hand — the e2e test never ran`); continue }
    }
    // a PASS row that cites no `(e2e: <id>)` cites the Target cell's test ids: the ledger decides, not the row's wording (L-036)
    const targetIds = (mapRow?.targetCell ?? '').match(ID) ?? []
    const citesId = /\(e2e:\s*(?:UI|API|INT)-[A-Z0-9_-]+/.test(src.line)
    if (strict && !citesId && targetIds.length === 0 && head.isTestDeferred !== true) { gaps.push(`${label}: no \`PASS (e2e: <test id>)\` and no test id in its Target cell — no e2e run is recorded for it`); continue }
    if (strict && head.isTestDeferred !== true) {
      const cited = citesId ? [...src.line.matchAll(/\(e2e:\s*([^)]*)\)/g)].flatMap(m => m[1]?.match(ID) ?? []) : targetIds
      // the cited test must be the ★'s own: when the Target cell names ids, a cited id matches one of them (a prefix: a family)
      const own = targetIds.length === 0 ? cited : cited.filter(c => targetIds.some(t => c === t || c.startsWith(`${t}-`) || t.startsWith(`${c}-`)))
      if (own.length === 0) { gaps.push(`${label}: the row cites ${cited.join(', ') || 'no id'}, not the ★'s test (${targetIds.join(', ')})`); continue }
      // per test id, its NEWEST line on code the ★'s files have not moved from decides — a later red run outranks an earlier green
      // a cited family coarser than the Target (`UI-LEADFEED` for `UI-LEADFEED-FILTER-04`) never widens it: the ledger
      // ids must sit under the Target's ids too
      const under = (id: string, xs: string[]) => xs.some(x => id === x || id.startsWith(`${x}-`))
      // a FAMILY Target (no trailing -NN: the ticket's new tests) is judged whole — every member that ran; a member in
      // e2e-known-red.txt is skipped by every run and never judged
      const family = targetIds.filter(t => !/-\d+[a-z]?$/.test(t))
      // the family's members THIS ticket wrote or ran as its own — named in verify.md (authored / changed / cited);
      // a GROUP is shared across tickets, and another ticket's red member is not this ★'s verdict
      const mine = new Set(docs.verify.match(ID) ?? [])
      const ids = [...new Set(ledger.filter(l => (under(l.id, own) || (under(l.id, family) && mine.has(l.id))) && (targetIds.length === 0 || under(l.id, targetIds)) && !knownRed.includes(l.id)).map(l => l.id))]
      // every line is judged on the ★'s Files; a failed line is set aside only when its OWN code is gone (some runtime
      // file moved since — the red-proof broke a file on purpose) AND the id ran green on exactly this code
      const e2eOk = (l: { e2e: string, file: string }) => { if (l.e2e === '' || e2eIds === null) return true; return l.e2e === e2eIdFor(l.file) }
      const exactGreen = (id: string) => ledger.some(l => l.id === id && (l.st === 'passed' || l.st === 'flaky') && e2eOk(l) && drift(l.tree, []) === null)
      const brokeOnPurpose = (l: { id: string, st: string, tree: string }) => l.st === 'failed' && drift(l.tree, []) !== null && exactGreen(l.id)
      const verdicts = ids.map(id => ledger.filter(l => l.id === id && e2eOk(l) && drift(l.tree, mapRow?.files ?? []) === null && !brokeOnPurpose(l)).pop()?.st ?? '')
      const green = verdicts.length > 0 && verdicts.some(s => s === 'passed' || s === 'flaky') && !verdicts.some(s => s === 'failed')
      if (!green) { gaps.push(`${label}: e2e-runs.tsv records no green run of ${own.join(', ')} on this code${verdicts.includes('failed') ? ' (its newest run failed)' : ''}`); continue }
    }
    // known-red is judged on the test(s) the row cites, exactly — a red SIBLING of the family (…-02) never blocks
    // a green -01; a row citing nothing falls back to the Target cell
    const citedNow = [...src.line.matchAll(/\(e2e:\s*([^)]*)\)/g)].flatMap(m => m[1]?.match(ID) ?? [])
    const red = citedNow.length > 0 ? citedNow.find(id => knownRed.includes(id)) : redOf(`${mapRow?.targetCell ?? ''} ${src.line}`)
    if (red !== undefined) gaps.push(`${label}: its test ${red} is in e2e-known-red.txt — skipped, not run`)
  }
  for (const g of gaps) console.log(`🔴 unproven-headline: ${g}`)
  if (foreign > 0) console.log(`🔵 ${foreign} file(s) from origin/main moved under a ★ since it ran (a rebase) — not the ticket's; CI judges them`)
  console.log(gaps.length === 0 ? 'SHIP-READY' : `UNPROVEN=${gaps.length}`)
  process.exit(gaps.length === 0 ? 0 : 1)
}
if (flag === '--json') {
  // written synchronously: into a pipe console.log is async, and process.exit dropped everything past the
  // first 64 KB — a 56-scenario plan's JSON came out cut and board.sh showed the ticket with no criteria
  const json = Buffer.from(`${JSON.stringify({ source, items, extras, findings, pending, verdict: lastVerdict(docs.verify) }, null, 1)}\n`)
  for (let at = 0; at < json.length; ) {
    try {
      at += writeSync(1, json, at)
    } catch (e) {
      const code = (e as NodeJS.ErrnoException).code
      if (code === 'EPIPE') break      // the reader is gone (`| head`): nothing left to write to
      if (code !== 'EAGAIN') throw e   // a full pipe: retry until the reader drains it
    }
  }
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
  // PLAN_BUDGET on: the hand reads are EVIDENCE — their own mark, counted apart, never the criterion's FAIL
  const evidence = byHand.filter(s => s.evidence === true)
  const hand = byHand.filter(s => s.evidence !== true)
  if (hand.length > 0) console.log(`        вручну ${hand.length}: ${hand.map(s => `${MARK[s.state]}${basis(s)}`).join(' ')}`)
  if (evidence.length > 0) console.log(`        ◇ EVIDENCE ${evidence.length} (вручну, не рахується у вердикт): ${evidence.map(s => `${MARK[s.state]}${basis(s)}`).join(' ')}`)
  if (a.note !== '' && (a.state === 'fail' || a.state === 'partial' || a.state === 'skipped')) console.log(`        ↳ ${cut(a.note, 100)}`)
}
if (extras.length > 0) console.log('поза AC:')
for (const x of extras) console.log(`${MARK[x.state]} ${x.origin === 'own' ? '+   ' : '◆   '}${cut(x.name, 60).padEnd(61)}${x.route}${basis(x)}`)
console.log('---')
for (const f of findings) console.log(`🟠 ${f.kind}: ${f.text}`)
for (const f of pending) console.log(`🔵 чекає перевірки · ${f.kind}: ${f.text}`)
console.log(findings.length === 0 ? `CLEAN${pending.length > 0 ? ` · чекає перевірки ${pending.length}` : ''}` : `FINDINGS=${findings.length}`)
process.exit(findings.length === 0 ? 0 : 1)
