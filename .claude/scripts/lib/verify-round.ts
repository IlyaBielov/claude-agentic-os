// verify-round.ts — the open verify round as a ledger: verify-flow.js's agents read their rows from it and write
// their verdicts through it, one script, one lock (ac-ledger.sh), so parallel drivers never clobber verify.md and a
// row is named the spec map's way at the moment it is written, not linted afterwards. Called by ac-ledger.ts for
// `rows` · `record` · `note` · `check` · `close`; rationale: .claude/rationale/verify.md § The ledger writes verify.md.
//
// rows    the open round's driven rows joined with the spec map, as JSON: what each one is (`mode`), its media index
//         `k`, `judged` — every ⏳ row, plus a judged `verify·e2e` row whose test is still not written (owed its author)
// record  stdin = verdict rows in verify.md's own form (`- [x] <title> — PASS: …` + indented sub-lines), a leading
//         `k=<n> ` when two rows share the title. Each replaces its row in place; `[extra] …` rows are added. A title
//         not the map's verbatim, a carried row, a missing verdict word, a check row with no run → the whole batch is refused
// note    stdin = `- ` lines under `### <section>` of the last round (Console / network · Performance · e2e suite),
//         a closed one too (above its verdict: the red-proof can come after it)
// check   stdin = the command of check row k; run in the worktree (`--ws`: the workspace root) in its own process
//         group, 300 s; output, exit code and tree id kept in checks/r<N>-row<k>.txt — the evidence `record` asks for
// close   the `### Verdict:` line, counted from the rows: a FAILED row → FAIL, a `⏳` left → PARTIAL, else PASS
//         (PLAN_BUDGET on: a FAILED `verify·manual` row that is not the ★ is EVIDENCE — named, never the round's FAIL)
// design  MICRO_ROUNDS=1 (os-rebuild 5.4): a `check` row «design-check PASS» (the planner's design-checklist row) runs
//         design-check.sh itself — `rows` gives it `command`, `check <k>` runs that command when stdin names none — so a
//         script measures the checklist, never a driver by eye
import { existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { normalize } from 'node:path'
import type { MapRow } from './criteria.ts'
import { isEvidenceRow, planBudget } from './criteria.ts'

type Ctx = { dir: string; wt: string; ws: string; tree: string; map: MapRow[]; scenariosMd: string; opts: string[]; fail: (why: string) => never }

const ROW = /^- (?:\[([ xX])\]\s*)?((?:🟢|🔴|🟠|🟤|⏳|✅|❌|🟡)\s*)?(.*)$/
const VERDICT = /^### Verdict[^:\n]*(?::[ \t]*|[ \t]*\n)(PARTIAL-PASS|PASS|FAIL|PARTIAL)/m
const SECTIONS = ['Console / network', 'Performance', 'e2e suite']
// `  route: manual` under a row: which map row a title shared by two runtime rows is (ac-ledger open writes it)
const ROUTE_SUB = /^\s+route:\s*(\w+)\s*$/
// MICRO_ROUNDS=1 (os-rebuild step 5): unset = the old behavior everywhere it is read
const microRounds = (): boolean => (process.env.MICRO_ROUNDS ?? '').trim() === '1'
const DESIGN_CHECK = new URL('../check/design-check.sh', import.meta.url).pathname
const isDesignRow = (m: MapRow | undefined): boolean => m !== undefined && m.route === 'check' && /design-check/i.test(`${m.name} ${m.targetCell}`)
const designCommand = (c: Ctx): string => `bash ${DESIGN_CHECK} ${c.dir.split('/').pop() ?? ''}`
const stdin = (): string => { try { return readFileSync(0, 'utf8').replace(/\r\n?/g, '\n') } catch { return '' } }

// ── the round: its place in verify.md and its rows ────────────────────────────────────────────────────────
type State = 'open' | 'pass' | 'fail' | 'skipped' | 'other'
type Line = { at: number; name: string; state: State; carried: boolean; extra: boolean; route: string }
type Slot = Line & { k: number; map: MapRow | undefined }
const lastRound = (c: Ctx) => {
  const md = existsSync(`${c.dir}/verify.md`) ? readFileSync(`${c.dir}/verify.md`, 'utf8') : ''
  const lines = md.split('\n')
  const start = lines.reduce((s, l, i) => (/^## round \d+/.test(l) ? i : s), -1)
  if (start === -1) c.fail('verify.md has no round — `ac-ledger.sh <KEY> open` first')
  const head = lines[start] ?? ''
  const n = Number(/^## round (\d+)/.exec(head)?.[1] ?? 0)
  const tree = /\btree ([0-9a-f]{40})\b/.exec(head)?.[1] ?? ''
  const closed = VERDICT.test(lines.slice(start).join('\n'))
  return { md, lines, start, n, tree, closed }
}
// the `### Acceptance criteria` section of the round: [first line after the heading, the next heading)
const acSection = (lines: string[], start: number): [number, number] => {
  const h = lines.findIndex((l, i) => i > start && /^### Acceptance criteria/i.test(l))
  if (h === -1) return [-1, -1]
  let end = h + 1
  while (end < lines.length && !/^#{2,3} /.test(lines[end] ?? '')) end++
  return [h + 1, end]
}
const runtime = (c: Ctx) => c.map.filter(m => m.route !== 'unit')
// the map's runtime names, longest first: a title may itself hold ` — `, so the name is found by the known titles
const namesOf = (c: Ctx) => [...new Set(runtime(c).map(m => m.name))].sort((a, b) => b.length - a.length)
const splitRow = (body: string, names: string[]): { name: string; rest: string } | null => {
  const known = names.find(n => body === n || body.startsWith(`${n} — `))
  if (known !== undefined) return { name: known, rest: body.slice(known.length).replace(/^ — /, '').trim() }
  const extra = /^(\[extra\][^—]*?)\s+—\s+(.*)$/i.exec(body)
  return extra === null ? null : { name: (extra[1] ?? '').trim(), rest: (extra[2] ?? '').trim() }
}
const subLinesEnd = (lines: string[], at: number) => {
  let j = at + 1
  while (j < lines.length && /^\s+\S/.test(lines[j] ?? '')) j++
  return j
}
const rowsIn = (c: Ctx, lines: string[], from: number, to: number): Line[] => {
  const names = namesOf(c)
  const out: Line[] = []
  for (let i = from; i < to; i++) {
    const m = ROW.exec(lines[i] ?? '')
    if (m === null) continue
    // `- 3 <title>`: an old row number — stripped only when the title itself does not start with digits
    const split = splitRow(m[3] ?? '', names) ?? splitRow((m[3] ?? '').replace(/^\d+\s+/, ''), names)
    if (split === null) continue
    const mark = (m[2] ?? '').trim()
    const word = /^([A-Z]+)/.exec(split.rest)?.[1] ?? ''
    const state: State = mark === '⏳' || /^not yet tested/i.test(split.rest) ? 'open'
      : word === 'PASS' ? 'pass' : word === 'FAILED' || word === 'FAIL' ? 'fail' : word === 'SKIPPED' || mark === '🟤' ? 'skipped' : 'other'
    const route = lines.slice(i + 1, subLinesEnd(lines, i)).map(l => ROUTE_SUB.exec(l)?.[1] ?? '').find(r => r !== '') ?? ''
    out.push({ at: i, name: split.name, state, carried: /^[A-Z]+\s*\(carried\b/.test(split.rest), extra: /^\[extra\]/i.test(split.name), route })
  }
  return out
}
// the round's driven rows (neither carried nor [extra]), each with its media index k — its place among them, stable
// because record replaces a row in place — and its map row: by its `route:` sub-line when the title is shared
const slots = (c: Ctx, lines: string[], start: number): Slot[] =>
  rowsIn(c, lines, ...acSection(lines, start)).filter(x => !x.carried && !x.extra).map((x, i) => {
    const same = runtime(c).filter(m => m.name === x.name)
    return { ...x, k: i + 1, map: same.find(m => x.route !== '' && m.route === x.route) ?? same[0] }
  })
// the ticket's e2e worktree files (relative to it) that hold a test id — a `verify·e2e` row's test exists once one does
export const e2eTestFiles = (ws: string, key: string, id: string): string[] => {
  const e2eWt = `${ws}/e2e-tests/.worktrees/${key}`
  if (id === '' || !existsSync(`${e2eWt}/tests`)) return []
  // a family id (`UI-LEADFEED-PERF`, no `-NN`) is written once any test of the family is
  const family = /-\d+$/.test(id) ? '' : '(-[A-Z0-9_]+)*'
  const g = spawnSync('grep', ['-rlE', `${id.replace(/[.+^${}()|[\]\\]/g, '\\$&')}${family}([^0-9A-Z_-]|$)`, `${e2eWt}/tests`], { encoding: 'utf8' })
  return (g.stdout ?? '').split('\n').filter(Boolean).map(f => f.slice(e2eWt.length + 1))
}
// A `verify·e2e` row's test: the id its row recorded when the test was written (`PASS (e2e: UI-…)`), else the Target
// cell's. An exact id (`…-NN`) is written once a test file holds it; an existing family (`UI-LEADFEED-PERF`) once any
// test of it does; a NEW family (`new UI-ASSETS-PAGE`) only by the id its own row recorded — the family may already
// exist on main, and two rows may share it. `stopped`: the author gave up on it (`  test: stopped — <why>` under the
// row's latest line), so the row is no longer owed its test — the gate decides (rules/flow-verify-design.md).
export const e2eTest = (m: MapRow, verifyMd: string, ws: string, key: string): { id: string; files: string[]; stopped: boolean } => {
  const lines = verifyMd.split('\n')
  let recorded = ''
  let last = -1
  for (let i = 0; i < lines.length; i++) {
    const l = lines[i] ?? ''
    if (!l.startsWith('- ') || !l.includes(`${m.name} — `)) continue
    const sub = lines.slice(i + 1, subLinesEnd(lines, i))
    const route = sub.map(x => ROUTE_SUB.exec(x)?.[1] ?? '').find(x => x !== '') ?? ''
    if (route !== '' && route !== m.route) continue
    last = i
    recorded = /\(e2e:\s*(UI-[A-Z0-9_]+(?:-[A-Z0-9_]+)*)/.exec(l)?.[1] ?? recorded
  }
  const stopped = last !== -1 && lines.slice(last + 1, subLinesEnd(lines, last)).some(x => /^\s+test:\s*stopped\b/.test(x))
  const target = m.target.replace(/^new\s+/i, '')
  const exact = (id: string) => /-\d+$/.test(id)
  const id = recorded !== '' ? recorded : target
  const files = recorded !== '' || exact(target) || (target !== '' && !/^new\s/i.test(m.target)) ? e2eTestFiles(ws, key, id) : []
  return { id, files, stopped }
}
// write-then-rename: a parallel reader (`rows`, `check`) never sees a half-written file
const write = (c: Ctx, lines: string[]) => {
  const tmp = `${c.dir}/.verify.md.${process.pid}.tmp`
  writeFileSync(tmp, lines.join('\n'))
  renameSync(tmp, `${c.dir}/verify.md`)
}

// ── the Assert via column (criteria.ts keeps Target and Files, not Assert) ────────────────────────────────
const assertOf = (c: Ctx, m: MapRow): string => {
  const at = c.scenariosMd.search(/^## Spec map/m)
  if (at === -1) return ''
  const lines = c.scenariosMd.slice(at).split('\n').slice(1)
  const head = lines.find(l => /^\|\s*Requirement/i.test(l))
  if (head === undefined) return ''
  const headCells = head.split(/(?<!\\)\|/).map(x => x.trim())
  const col = headCells.findIndex(x => /^assert/i.test(x))
  if (col === -1) return ''
  const fromEnd = headCells.length - col
  for (const l of lines) {
    if (/^#{1,2} /.test(l)) break
    const cells = l.split(/(?<!\\)\|/).map(x => x.trim())
    if (!l.startsWith('|') || l === head || cells.length < headCells.length || cells[1] !== m.name) continue
    // the row of that title whose Target cell is this map row's
    if (!l.includes(m.targetCell)) continue
    return cells[cells.length - fromEnd] ?? ''
  }
  return ''
}

// ── rows ──────────────────────────────────────────────────────────────────────────────────────────────────
const rowsJson = (c: Ctx) => {
  const r = lastRound(c)
  const key = c.dir.split('/').pop() ?? ''
  const rows = []
  for (const s of slots(c, r.lines, r.start)) {
    const m = s.map
    if (m === undefined) continue
    const test = m.route === 'e2e' ? e2eTest(m, r.md, c.ws, key) : { id: '', files: [], stopped: false }
    const id = test.id
    const files = test.files
    // PLAN_BUDGET on: only a ★ or a P1 row is owed a durable test; a P2/P3 e2e row is proven by hand (step 2.9)
    const authorable = planBudget() === '' || m.headline || m.tier === 'P1'
    const owed = m.route === 'e2e' && !m.isTestDeferred && files.length === 0 && !test.stopped && authorable
    // a judged row stays out, except a PASS e2e row still owed its test (a run cut off before its author)
    if (s.state !== 'open' && !(owed && s.state === 'pass')) continue
    const mode = m.route === 'check' ? 'check' : m.route === 'e2e' && !m.isTestDeferred ? (owed ? 'author' : files.length > 0 ? 'e2e-wait' : 'drive') : 'drive'
    const ac = m.parents[0]
    rows.push({
      k: s.k, name: m.name, route: m.route, headline: m.headline, mode, judged: s.state !== 'open', group: ac === undefined ? 'own' : `AC${ac}`,
      acs: m.parents, target: m.targetCell, assert: assertOf(c, m), files: m.files, testId: id, testFiles: files,
      deferred: m.isTestDeferred, manualHead: m.isManualHead === true, tier: m.tier, shared: runtime(c).filter(x => x.name === m.name).length > 1,
      ...(microRounds() && isDesignRow(m) ? { command: designCommand(c), design: true } : {}),
    })
  }
  return { round: r.n, tree: r.tree, closed: r.closed, rows }
}

// ── record ────────────────────────────────────────────────────────────────────────────────────────────────
const checkFile = (c: Ctx, n: number, k: number) => `${c.dir}/checks/r${n}-row${k}.txt`
// `shot:` / `clip:` sub-lines (rules/flow-verify-media.md) keep only a file of THIS round's screens/r<N>/ that exists, as a
// path relative to the work dir: an earlier round's picture under a re-check would show the person a PASS this round
// never saw, and a missing file is a dead link. A dropped line is named, never a refusal — media is not proof.
const MEDIA_SUB = /^(\s+)(shot|clip):\s*`?(\S+?)`?(\s+[—–-]\s+.*)?$/
const keepMedia = (c: Ctx, n: number, sub: string[], dropped: string[]): string[] => sub.flatMap(l => {
  const m = MEDIA_SUB.exec(l)
  if (m === null) return [l]
  const [, pad = '  ', kind = 'shot', raw = '', caption = ''] = m
  const rel = normalize(raw.startsWith(`${c.dir}/`) ? raw.slice(c.dir.length + 1) : raw)
  const ext = kind === 'shot' ? /\.(png|jpe?g|webp)$/i : /\.webm$/i
  const why = !rel.startsWith(`screens/r${n}/`) ? `not in this round's screens/r${n}/`
    : !ext.test(rel) ? `not a ${kind === 'shot' ? 'png / jpeg / webp' : 'webm'} file`
    : !existsSync(`${c.dir}/${rel}`) ? `no such file${kind === 'clip' ? ' — run video-stop before record' : ''}` : ''
  if (why !== '') { dropped.push(`${kind} ${raw} — ${why}`); return [] }
  return [`${pad}${kind}: ${rel}${caption}`]
})
const record = (c: Ctx) => {
  const r = lastRound(c)
  if (r.closed) c.fail(`round ${r.n} already has its verdict — open a new round, never rewrite a closed one`)
  if (acSection(r.lines, r.start)[0] === -1) c.fail(`round ${r.n} has no ### Acceptance criteria section`)
  const names = namesOf(c)
  // the batch: a row and its sub-lines, the sub-lines' own nesting kept under a 2-space base
  const blocks: string[][] = []
  for (const l of stdin().split('\n')) {
    if (/^- /.test(l)) blocks.push([l])
    else if (/^\s+\S/.test(l) && blocks.length > 0) blocks[blocks.length - 1]?.push(l)
    else if (l.trim() !== '') c.fail(`not a row or an indented sub-line: «${l.slice(0, 80)}»`)
  }
  if (blocks.length === 0) c.fail('no rows on stdin — `- [x] <scenario title> — PASS: …`, sub-lines indented')
  const reindent = (sub: string[]) => {
    const base = Math.min(...sub.map(l => /^\s*/.exec(l)?.[0].length ?? 0))
    return sub.filter(l => !ROUTE_SUB.test(l)).map(l => `  ${l.slice(base)}`)
  }
  const all = slots(c, r.lines, r.start)
  const errors: string[] = []
  const warnings: string[] = []
  const edits: { name: string; text: string[]; slot: Slot | undefined }[] = []
  for (const b of blocks) {
    let body = (b[0] ?? '').replace(ROW, '$3')
    const kSaid = /^k=(\d+)\s+/.exec(body)
    if (kSaid !== null) body = body.slice(kSaid[0].length)
    const split = splitRow(body, names) ?? splitRow(body.replace(/^\d+\s+/, ''), names)
    if (split === null) {
      const head = (body.split(' — ')[0] ?? '').toLowerCase().slice(0, 25)
      const near = names.filter(n => n.toLowerCase().includes(head)).slice(0, 2)
      errors.push(`«${body.slice(0, 90)}» names no runtime scenario of the spec map verbatim${near.length > 0 ? ` (did you mean «${near.join('» / «')}»?)` : ''} — copy the title from \`ac-ledger.sh <KEY> rows\`, or prefix a check outside the map with [extra]`)
      continue
    }
    const word = /^(PASS|FAILED|FAIL|SKIPPED)\b/.exec(split.rest)?.[1]
    if (word === undefined) { errors.push(`«${split.name}»: the note must start with PASS / FAILED / SKIPPED (got «${split.rest.slice(0, 40)}»)`); continue }
    const rest = word === 'FAIL' ? split.rest.replace(/^FAIL\b/, 'FAILED') : split.rest
    if (/^[A-Z]+\s*\(carried\b/.test(rest)) { errors.push(`«${split.name}»: «carried» is ac-ledger open's word — a driven row says what was driven`); continue }
    const dropped: string[] = []
    const sub = keepMedia(c, r.n, reindent(b.slice(1)), dropped)
    for (const d of dropped) warnings.push(`🟠 «${split.name}»: ${d} — the line is dropped`)
    const mark = word === 'PASS' ? '- [x] ' : word === 'SKIPPED' ? '- 🟤 ' : '- [ ] '
    const text = [`${mark}${split.name} — ${rest}`, ...sub]
    if (/^\[extra\]/i.test(split.name)) { edits.push({ name: split.name, text, slot: undefined }); continue }
    // which row: `k=<n>` when said, else the only row of that title (its first ⏳ one when it is judged twice)
    const mine = all.filter(s => s.name === split.name)
    let slot: Slot | undefined
    if (kSaid !== null) {
      slot = mine.find(s => s.k === Number(kSaid[1]))
      if (slot === undefined) { errors.push(`«${split.name}»: k=${kSaid[1]} is not a row of that title in round ${r.n} (its rows: ${mine.map(s => `k=${s.k}`).join(', ') || 'none'})`); continue }
    } else {
      const routes = new Set(mine.map(s => s.map?.route))
      if (routes.size > 1) { errors.push(`«${split.name}» is the title of ${mine.length} rows (${mine.map(s => `k=${s.k} ${s.map?.route}`).join(', ')}) — start the row with its \`k=<n> \``); continue }
      slot = mine.find(s => s.state === 'open') ?? mine[mine.length - 1]
    }
    if (slot === undefined) {
      const carried = rowsIn(c, r.lines, ...acSection(r.lines, r.start)).some(x => x.name === split.name && x.carried)
      errors.push(carried
        ? `«${split.name}» is carried in round ${r.n} — a carried row is never re-judged here; ask the caller to drive it (--drive)`
        : `«${split.name}» has no row in round ${r.n} — it is not this round's to judge (ac-ledger plan decided)`)
      continue
    }
    if (slot.map?.route === 'check' && word !== 'SKIPPED') {
      const ran = existsSync(checkFile(c, r.n, slot.k))
      if (ran) { if (!sub.some(s => /^\s+ran:/.test(s))) text.splice(1, 0, `  ran: checks/r${r.n}-row${slot.k}.txt`) }
      else if (!sub.some(s => /^\s+by hand:\s*\S/.test(s))) {
        errors.push(`«${split.name}» is a check row: run its command through \`ac-ledger.sh <KEY> check ${slot.k}\` first (its output is the evidence), or add an indented \`by hand: <why no command proves it>\` sub-line`)
        continue
      }
    }
    // the shared-title marker survives the rewrite: the next reader must still tell the two rows apart
    if (slot.route !== '') text.splice(1, 0, `  route: ${slot.route}`)
    // a row driven by hand this round with no video: the person sees no take of it (rules/flow-verify-media.md)
    const isByHand = (slot.map?.route === 'manual' || slot.map?.route === 'e2e') && !/^PASS \(e2e:/.test(rest)
    if (slot.state === 'open' && word !== 'SKIPPED' && isByHand && !sub.some(s => /^\s+clip:/.test(s))) {
      warnings.push(`🔵 «${split.name}»: no clip — a row driven by hand gets screens/r${r.n}/row${slot.k}.webm (record it again with the clip: line once video-stop wrote it)`)
    }
    edits.push({ name: split.name, text, slot })
  }
  if (errors.length > 0) { for (const e of errors) console.log(`✗ ${e}`); c.fail(`${errors.length} of ${blocks.length} row(s) refused — nothing written; fix them and record the batch again`) }
  let lines = r.lines
  for (const e of edits) {
    const [, t] = acSection(lines, r.start)
    if (e.slot === undefined) {
      // an [extra] row is added, never merged into another of the same name — two findings stay two
      if (!lines.slice(r.start).includes(e.text[0] ?? '')) lines = [...lines.slice(0, t), ...e.text, ...lines.slice(t)]
      continue
    }
    // the slot found again by k: earlier edits of this batch moved the lines below them
    const now = slots(c, lines, r.start).find(s => s.k === e.slot?.k)
    if (now === undefined) c.fail(`row k=${e.slot.k} vanished while recording — nothing written`)
    // a re-record (the author's `PASS (e2e: …)` over the driver's hand PASS) keeps what the earlier record saw —
    // its shots, clips, repro — unless it brings its own of that kind, and the earlier note as `earlier:`
    let text = e.text
    if (now.state !== 'open') {
      // the earlier sub-lines as groups: a `kind:` line with the deeper lines under it (a multi-step repro)
      const groups: { kind: string; lines: string[] }[] = []
      for (const l of lines.slice(now.at + 1, subLinesEnd(lines, now.at))) {
        const head = /^ {2}(?! )([\w ]+?):/.exec(l)
        if (head !== null || groups.length === 0) groups.push({ kind: head?.[1] ?? '', lines: [l] })
        else groups[groups.length - 1]?.lines.push(l)
      }
      const kind = (l: string) => /^ {2}(?! )([\w ]+?):/.exec(l)?.[1] ?? ''
      const given = new Set(text.slice(1).map(kind))
      const said = (lines[now.at] ?? '').split(' — ').slice(1).join(' — ')
      const now2 = (text[0] ?? '').split(' — ').slice(1).join(' — ')
      // pictures of a PASS never stand under a FAILED re-check (criteria.ts verifyRows), nor the other way round
      const sameWord = /^[A-Z]+/.exec(said)?.[0] === /^[A-Z]+/.exec(now2)?.[0]
      const keep = groups.filter(g => g.kind !== '' && !given.has(g.kind) && g.kind !== 'route' && g.kind !== 'earlier'
        && (sameWord || (g.kind !== 'shot' && g.kind !== 'clip'))).flatMap(g => g.lines)
      text = [...text, ...keep, ...(said !== '' && said !== now2 ? [`  earlier: ${said}`] : [])]
      // a clip added to the shots kept from before still goes last: shots first, then the video (rules/flow-verify-media.md)
      const isMedia = (l: string) => /^ {2}(shot|clip):/.test(l)
      const sub = text.slice(1)
      text = [text[0] ?? '', ...sub.filter(l => !isMedia(l)), ...sub.filter(l => l.startsWith('  shot:')), ...sub.filter(l => l.startsWith('  clip:'))]
    }
    lines = [...lines.slice(0, now.at), ...text, ...lines.slice(subLinesEnd(lines, now.at))]
  }
  write(c, lines)
  const left = slots(c, lines, r.start).filter(x => x.state === 'open').length
  for (const w of warnings) console.log(w)
  console.log(`RECORDED: ${edits.length} row(s) in round ${r.n} · ${left} ⏳ left`)
}

// ── note ──────────────────────────────────────────────────────────────────────────────────────────────────
const note = (c: Ctx) => {
  const section = c.opts[0] ?? ''
  if (!SECTIONS.includes(section)) c.fail(`note: the section is one of ${SECTIONS.map(s => `«${s}»`).join(' · ')}`)
  const r = lastRound(c)
  // a closed round still takes notes (the red-proof runs after the verdict when the review comes back late);
  // they go above its `### Verdict` line, never a row
  const add = stdin().split('\n').filter(l => l.trim() !== '')
  if (add.length === 0) c.fail('no lines on stdin')
  const bad = add.find(l => !/^- |^\s+\S/.test(l))
  if (bad !== undefined) c.fail(`a note line starts with «- » (or is an indented sub-line): «${bad.slice(0, 80)}»`)
  const lines = r.lines
  const h = lines.findIndex((l, i) => i > r.start && l.trim() === `### ${section}`)
  const verdict = lines.findIndex((l, i) => i > r.start && /^### Verdict/.test(l))
  let at: number
  if (h === -1 && verdict !== -1) {
    lines.splice(verdict, 0, `### ${section}`, '')
    at = verdict + 1
  } else if (h === -1) {
    // a new section goes at the round's end, after one blank line
    while (lines.length > r.start + 1 && (lines[lines.length - 1] ?? '') === '') lines.pop()
    lines.push('', `### ${section}`)
    at = lines.length
  } else {
    at = h + 1
    while (at < lines.length && !/^#{2,3} /.test(lines[at] ?? '') && (lines[at] ?? '').trim() !== '') at++
  }
  lines.splice(at, 0, ...add)
  if ((lines[lines.length - 1] ?? '') !== '') lines.push('')
  write(c, lines)
  console.log(`NOTED: ${add.length} line(s) under ### ${section} of round ${r.n}`)
}

// ── check ─────────────────────────────────────────────────────────────────────────────────────────────────
// its own process group, killed whole at the limit: a build or a gate left behind would hold the heavy lock
// output into a file, not a pipe: a background child left holding stdout must not keep the call open; the group is
// killed after a normal end too, so nothing the command started outlives it
const GROUP_RUN = 'setsid bash -c "$1" >"$3" 2>&1 </dev/null & p=$!; ( trap \'kill $t 2>/dev/null; exit 0\' TERM; sleep "$2" & t=$!; wait $t; : >"$3.killed"; kill -TERM -- -$p; sleep 5; kill -KILL -- -$p ) >/dev/null 2>&1 & w=$!; wait $p; rc=$?; kill $w 2>/dev/null; kill -TERM -- -$p 2>/dev/null; exit $rc'
const check = (c: Ctx) => {
  const k = Number(c.opts[0] ?? '')
  if (!Number.isInteger(k) || k < 1) c.fail('check: usage `ac-ledger.sh <KEY> check <k> [--ws] <<< "<command>"` — k from `rows`')
  const r = lastRound(c)
  if (r.closed) c.fail(`round ${r.n} already has its verdict`)
  const row = slots(c, r.lines, r.start).find(x => x.k === k)
  if (row === undefined) c.fail(`no driven row k=${k} in round ${r.n}`)
  if (row.map?.route !== 'check') c.fail(`row k=${k} «${row.name}» is a ${row.map?.route ?? 'unknown'} row, not a check`)
  const given = stdin().trim()
  // a design row (MICRO_ROUNDS=1) runs design-check.sh — the caller's own design-check call (a --route, a --bp) is kept
  const design = microRounds() && isDesignRow(row.map)
  const cmd = design && !/design-check\.sh/.test(given) ? designCommand(c) : given
  if (cmd === '') c.fail('no command on stdin')
  const cwd = c.opts.includes('--ws') ? c.ws : c.wt
  const t0 = process.hrtime.bigint()
  mkdirSync(`${c.dir}/checks`, { recursive: true })
  const raw = `${c.dir}/checks/.r${r.n}-row${k}.${process.pid}.out`
  const run = spawnSync('bash', ['-c', GROUP_RUN, '_', cmd, '300', raw], { cwd, encoding: 'utf8', timeout: 330_000 })
  const secs = Number(process.hrtime.bigint() - t0) / 1e9
  let out = ''
  try { out = readFileSync(raw, 'utf8'); rmSync(raw) } catch { out = '(no output captured)' }
  const killed = existsSync(`${raw}.killed`)
  if (killed) rmSync(`${raw}.killed`)
  const rc = run.error !== undefined ? `error: ${run.error.message}` : killed ? `${run.status} (killed at 300 s)` : String(run.status)
  const file = checkFile(c, r.n, k)
  const lines = out.split('\n')
  const kept = lines.length > 400 ? [...lines.slice(0, 200), `… ${lines.length - 400} line(s) cut …`, ...lines.slice(-200)] : lines
  writeFileSync(file, [`# check · round ${r.n} · row ${k} · ${row.name}`, `# cwd: ${cwd}`, `# tree: ${c.tree}`, `# rc: ${rc} · ${secs.toFixed(1)} s`, '# command:', ...cmd.split('\n').map(l => `#   ${l}`), '', ...kept].join('\n'))
  console.log(kept.slice(-40).join('\n'))
  console.log(`assert via: ${(row.map === undefined ? '' : assertOf(c, row.map)) || '(the Assert via cell is empty)'}`)
  console.log(`RAN: row ${k} · rc=${rc} · ${secs.toFixed(1)} s · ${file.slice(c.dir.length + 1)} — compare with Assert via, then record the row`)
}

// ── close ─────────────────────────────────────────────────────────────────────────────────────────────────
const close = (c: Ctx) => {
  const r = lastRound(c)
  if (r.closed) c.fail(`round ${r.n} already has its verdict`)
  const lines = r.lines
  const [from, to] = acSection(lines, r.start)
  const all = rowsIn(c, lines, from, to)
  // a ⏳ row the parser cannot place (its title left the map mid-round) is still not judged
  const lost = lines.slice(from, to).filter((l, i) => /^- (?:\[ \]\s*)?⏳|^- .* — not yet tested$/.test(l) && !all.some(x => x.at === from + i))
  if (lost.length > 0) c.fail(`${lost.length} ⏳ row(s) name no runtime scenario of the spec map (renamed mid-round?): ${lost.map(l => `«${l.slice(0, 80)}»`).join(', ')} — fix the title or open a new round`)
  const driven = all.filter(x => !x.carried && !x.extra)
  // an [extra] finding judged twice under one name counts by its latest record (a retraction is a PASS after it)
  const extra = [...new Map(all.filter(x => x.extra).map(x => [x.name, x.state])).values()]
  // PLAN_BUDGET on: a hand read that is not the ★ is EVIDENCE under its criterion — it stays in verify.md and at the
  // gate, but never makes the round FAIL nor opens a fix-list item (skills/dev-review/SKILL.md)
  const mapOf = (x: Line) => { const same = runtime(c).filter(m => m.name === x.name); return same.find(m => x.route !== '' && m.route === x.route) ?? same[0] }
  const evidence = all.filter(x => !x.extra && x.state === 'fail' && (m => m !== undefined && isEvidenceRow(m))(mapOf(x)))
  const failed = all.filter(x => !x.extra && x.state === 'fail').length - evidence.length + extra.filter(s => s === 'fail').length
  const open = driven.filter(x => x.state === 'open' || x.state === 'other').length
  const skipped = driven.filter(x => x.state === 'skipped').length
  const word = failed > 0 ? 'FAIL' : open > 0 ? 'PARTIAL' : 'PASS'
  const why = c.opts.join(' ').trim()
  const carried = all.filter(x => x.carried).length
  while ((lines[lines.length - 1] ?? '') === '') lines.pop()
  lines.push('', `### Verdict: ${word} (${driven.length - open}/${driven.length} judged · ${failed} FAILED · ${skipped} 🟤 · ${carried} carried${extra.length > 0 ? ` · ${extra.length} extra` : ''}${open > 0 ? ` · ${open} ⏳` : ''}${evidence.length > 0 ? ` · ${evidence.length} EVIDENCE FAILED` : ''})${why === '' ? '' : ` — ${why}`}`, '')
  write(c, lines)
  if (r.tree !== '' && c.tree !== r.tree) console.log(`🟠 the worktree moved since round ${r.n} opened (${r.tree.slice(0, 9)} → ${c.tree.slice(0, 9)}): its rows judged the older code`)
  for (const x of evidence) console.log(`🔵 EVIDENCE «${x.name}» — FAILED вручну: видно у verify.md і на гейті, у вердикт і fix-list не йде`)
  console.log(`CLOSED: round ${r.n} — ${word}`)
}

export const verifyRound = (mode: string, c: Ctx): void => {
  if (mode === 'rows') console.log(JSON.stringify(rowsJson(c), null, c.opts.includes('--pretty') ? 2 : 0))
  else if (mode === 'record') record(c)
  else if (mode === 'note') note(c)
  else if (mode === 'check') check(c)
  else if (mode === 'close') close(c)
}
