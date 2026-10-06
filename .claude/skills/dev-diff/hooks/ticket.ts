import type { Finding, GatePart, PullRequest, SpecMark, TicketPhase } from '../types'

// Reads a ticket's work/<KEY>/ artifacts the way statusline.sh does, so the pane
// and the status line never disagree about a ticket's phase or its 🔒.

// Board order; `analyze` is a sub-step of Plan: its done shows Plan in flight (never 🔒).
const RANK: Record<string, number> = {
  research: 1, workspace: 2, plan: 3, certify: 4, implement: 5,
  verify: 6, review: 7, ship: 8, 'report-back': 9, merge: 10,
}
const LABEL: Record<string, string> = {
  research: 'Research', workspace: 'Workspace', plan: 'Plan', certify: 'Specs', implement: 'Implement',
  verify: 'Verify', review: 'Review', ship: 'Commit & PR', 'report-back': 'Impact', merge: 'Merge',
}
const TOKENS = new Set([...Object.keys(RANK), 'analyze'])
const GATED = new Set(['research', 'plan', 'certify', 'implement', 'verify', 'review', 'ship', 'report-back', 'merge'])
const BOARD = new Set(['plan', 'certify', 'implement', 'verify', 'review', 'ship', 'report-back', 'merge'])
// ship / merge: the human OKs the outward action before it reports done.
const PRE = new Set(['ship', 'merge'])

// The round semantics of scripts/lib/state-machine.awk, ported: a `<t> done` opens a
// round, `<t> gate: approved` pairs with it, a board phase's done/skip closes every
// later round (a loop-back). The current phase is the LAST token line,
// a `<t> started` included.
export const parsePhase = (stateMd: string): TicketPhase | null => {
  const open = new Map<string, boolean>()
  const paired = new Map<string, boolean>()
  const held = new Map<string, boolean>()
  const close = (t: string) => {
    for (const u of GATED) {
      if ((RANK[u] ?? 0) > (RANK[t] ?? 0)) { open.set(u, false); paired.set(u, false); held.set(u, false) }
    }
  }
  let cur = ''
  let kind = ''
  let isSynced = false
  for (const line of stateMd.split('\n')) {
    const lower = line.trim().toLowerCase()
    if (lower === '' || lower.startsWith('#') || lower.startsWith('note:')) continue
    if (lower.startsWith('spec-sync done')) { isSynced = true; continue }
    const [t = '', w2 = '', w3 = ''] = lower.split(/\s+/)
    if (!TOKENS.has(t)) continue
    // `<t> started` (state-log.sh begin): the step in flight, no round effect.
    if (w2 === 'started:') {
      if (t in RANK) { cur = t; kind = 'active' }
      continue
    }
    let kd: string
    if (w2.startsWith('done')) kd = 'done'
    else if (w2 === 'gate:' && w3 === 'approved') kd = 'gate'
    else if (w2.startsWith('skipped')) kd = 'skipped'
    else continue
    if (kd === 'done') {
      if (BOARD.has(t)) close(t)
      open.set(t, true); paired.set(t, held.get(t) === true); held.set(t, false)
    } else if (kd === 'skipped') {
      if (BOARD.has(t)) close(t)
      open.set(t, false); paired.set(t, false); held.set(t, false)
    } else if (open.get(t) === true && paired.get(t) !== true) {
      paired.set(t, true)
    } else if (PRE.has(t) && held.get(t) !== true) {
      held.set(t, true)
    }
    if (t in RANK) { cur = t; kind = kd }
    else if (t === 'analyze' && kd === 'done' && cur !== 'plan') { cur = 'plan'; kind = 'active' }
  }
  if (isSynced) return { token: 'spec-sync', label: 'Synced', step: 11, isGate: false }
  if (cur === '') return null
  const isGate = kind === 'done' && GATED.has(cur) && open.get(cur) === true && paired.get(cur) !== true && held.get(cur) !== true
  return { token: cur, label: LABEL[cur] ?? cur, step: RANK[cur] ?? 0, isGate }
}

// `# ISTL-7700 — [Refactor&Optimization] Third-party CSS …` → `Third-party CSS …`
// (the bracketed tags go, as on the status line).
export const parseTitle = (ticketMd: string, key: string): string => {
  const line = ticketMd.split('\n').find(l => l.startsWith(`# ${key}`)) ?? ''
  return line.slice(2 + key.length).replace(/^\s*[—–-]\s*/, '').replace(/\[[^\]]*\]/g, '').replace(/\s{2,}/g, ' ').trim()
}

const EXT = '(?:ts|tsx|js|mjs|html|scss|css|json)'
const PATH_RE = new RegExp(`[\\w.@/-]+\\.${EXT}\\b`, 'g')
// Sections that argue about the change rather than name its files.
const NOT_SCOPE = new Set(['Decisions', 'Risks', 'Measurement', 'Open', 'Brief', 'Index'])

// Every file and folder the plan's scope names: plan.md up to its Brief (not
// Decisions / Risks / Measurement / Open questions, not a "Files to read"
// context line), plus whatever the open fix round and the scenarios' spec map
// name. Folders come back with a trailing '/'.
export const scopeTokens = (planMd: string, others: readonly string[]): string[] => {
  const kept: string[] = []
  let isIn = true
  for (const line of planMd.split('\n')) {
    const h = /^#{2,3}\s+(?:Plan:.*|(\w+))/.exec(line)
    if (h !== null) { isIn = h[1] === undefined || !NOT_SCOPE.has(h[1]); continue }
    if (isIn && !/^\s*-\s*Files to read/i.test(line)) kept.push(line)
  }
  const text = [kept.join('\n'), ...others].join('\n')
    // `x.component.{ts,scss}` · `x.component.ts|.html` · `x.component.ts` + `.scss`: one path per extension
    .replace(/([\w.@/-]+)\.\{([\w.,]+)\}/g, (_m, stem: string, exts: string) => exts.split(',').map(x => `${stem}.${x}`).join(' '))
    .replace(new RegExp(`([\\w.@/-]+)\\.(${EXT})((?:\\|\\.${EXT})+)`, 'g'), (_m, stem: string, ext: string, more: string) =>
      [`${stem}.${ext}`, ...more.split('|').filter(x => x !== '').map(x => `${stem}${x}`)].join(' '))
    .replace(new RegExp(`([\\w.@/-]+)\\.(${EXT})\` \\+ \`\\.(${EXT})\``, 'g'), (_m, stem: string, a: string, b: string) => `${stem}.${a} ${stem}.${b}`)
  const dirs = [...text.matchAll(/`((?:…\/|\.\.\.\/)?[\w.@-]+(?:\/[\w.@-]+)*\/)`/g)]
    .map(m => `${(m[1] ?? '').replace(/^(?:…|\.\.\.)\//, '')}`)
  return [...new Set([...(text.match(PATH_RE) ?? []), ...dirs])]
}

const baseOf = (p: string) => p.slice(p.lastIndexOf('/') + 1)
const dirOf = (p: string) => p.slice(0, Math.max(0, p.lastIndexOf('/')))

// An Angular unit: chat.module.ts names chat.component.html beside it (the plan
// says "module imports + tag"; the tag lives in the template).
const unitOf = (p: string) => /^(.+)\.(?:component|module)\.(?:ts|html|scss|css)$/.exec(baseOf(p))?.[1] ?? null

// A full path, a path tail, a bare file name, a folder, or the same Angular unit
// the plan names. A spec counts as planned when the file it covers is.
export const isPlanned = (path: string, tokens: readonly string[]): boolean => {
  const hit = (p: string) =>
    tokens.some(t => {
      if (t.endsWith('/')) return `/${dirOf(p)}/`.includes(`/${t}`)
      if (t.includes('/') ? p === t || p.endsWith(`/${t}`) : baseOf(p) === t) return true
      const unit = unitOf(t)
      return unit !== null && unit === unitOf(p) && (!t.includes('/') || dirOf(p).endsWith(dirOf(t)))
    })
  return hit(path) || (/\.spec\.ts$/.test(path) && hit(path.replace(/\.spec\.ts$/, '.ts')))
}

// spec-tamper.md headings: `## 🔴 TAMPERED? \`path\` vs frozen RED — reason`.
export const parseTamper = (md: string): Map<string, { level: SpecMark['level']; word: string; note: string }> => {
  const out = new Map<string, { level: SpecMark['level']; word: string; note: string }>()
  for (const m of md.matchAll(/^## (\S+) (\S+) `([^`]+)`[^—\n]*(?:— (.*))?$/gm)) {
    const level = m[1] === '🔴' ? 'red' : m[1] === '🟠' ? 'amber' : 'ok'
    out.set(m[3] ?? '', { level, word: m[2] ?? '', note: (m[4] ?? '').trim() })
  }
  return out
}

// The status line's probes cache: `SV ISTL-7746 🟢` (listening) · 🟠 (our serve is starting) · 🟤 (stopped).
export const parseServe = (probes: string, key: string): 'up' | 'boot' | 'down' | null => {
  const m = new RegExp(`^SV ${key} (\\S+)`, 'm').exec(probes)
  if (m === null) return null
  return m[1] === '🟢' ? 'up' : m[1] === '🟠' ? 'boot' : 'down'
}

// `git merge-tree --write-tree --name-only --no-messages`: the tree id, then one conflicted path per line.
export const parseConflicts = (out: string): string[] | null => {
  const exit = /^exit:(\d+)$/m.exec(out)?.[1]
  if (exit === undefined || (exit !== '0' && exit !== '1')) return null
  const lines = out.slice(0, out.search(/^exit:/m)).split('\n').map(l => l.trim()).filter(l => l !== '')
  return exit === '0' ? [] : lines.slice(1)
}

// `.worktrees/.ports`: `ISTL-7746=4204`
export const parsePort = (ports: string, key: string): number | null => {
  const m = new RegExp(`^${key}=(\\d+)$`, 'm').exec(ports)
  return m ? Number(m[1]) : null
}

// The status line's PR cache: `<num> <STATE> <ci> <review> <mergeable> <base> <head>`.
export const parsePr = (cache: string, branch: string): PullRequest | null => {
  for (const line of cache.split('\n')) {
    const [num, state, ci, review, mergeable, , head] = line.split(' ')
    if (head === branch && num !== undefined && /^\d+$/.test(num)) {
      return { num: Number(num), state: (state ?? '').toLowerCase(), ci: ci ?? '', review: review ?? '', mergeable: mergeable ?? '' }
    }
  }
  return null
}

// The last `## round N …` section of a rounds file (verify.md · review.md · fix-list.md).
export const lastRound = (md: string): { n: number; head: string; body: string } | null => {
  const parts = md.split(/^(?=## round \d+)/m).filter(p => p.startsWith('## round '))
  const last = parts[parts.length - 1]
  if (last === undefined) return null
  const nl = last.indexOf('\n')
  const head = nl === -1 ? last : last.slice(0, nl)
  return { n: Number(/^## round (\d+)/.exec(head)?.[1] ?? 0), head, body: nl === -1 ? '' : last.slice(nl + 1) }
}

const plural = (n: number, one: string, many = `${one}s`) => `${n} ${n === 1 ? one : many}`

// `- 🟡 dim · \`src/a.ts:111\` — text` · `- \`src/a.ts:86\` — text` · `- FAILED · … · \`src/b.scss\` — text`
const findingOf = (item: string, level: Finding['level']): Finding | null => {
  const m = /`([^`\s]+?\.[a-z]+)(?::(\d+))?[^`]*`/.exec(item)
  if (m === null) return null
  const dash = item.indexOf(' — ', m.index)
  return {
    path: m[1] ?? '',
    line: m[2] === undefined ? null : Number(m[2]),
    level,
    text: (dash === -1 ? item.slice(m.index + m[0].length) : item.slice(dash + 3)).trim(),
  }
}

// fix-list.md: a round stays open until its `closed:` line.
export const parseFixRound = (md: string) => {
  const round = lastRound(md)
  if (round === null) return null
  const items = round.body.split('\n').filter(l => /^- /.test(l) && !/^- done-by/.test(l))
  return {
    n: round.n,
    from: /from (\S+)/.exec(round.head)?.[1] ?? '',
    isOpen: !/^closed:/m.test(round.body),
    count: items.length,
    findings: items
      .map(l => findingOf(l, /^- (?:🔴|FAILED)/.test(l) ? 'red' : 'amber'))
      .filter((f): f is Finding => f !== null),
  }
}

// review.md, last round: `… · 1 blocking / 25 non-blocking …` and one `- \`path:line\` — text` per finding,
// its level from the heading above it.
export const parseReview = (md: string) => {
  const round = lastRound(md)
  if (round === null) return null
  const counts = /(\d+) blocking \/ (\d+) non-blocking/.exec(round.head)
  const findings: Finding[] = []
  let level: Finding['level'] = 'amber'
  for (const line of round.body.split('\n')) {
    const h = /^### (\S+)/.exec(line)
    if (h !== null) { level = h[1] === '🔴' ? 'red' : h[1] === '🟡' ? 'amber' : 'dim'; continue }
    if (/^- `/.test(line)) {
      const f = findingOf(line, level)
      if (f !== null) findings.push(f)
    }
  }
  return {
    n: round.n,
    blocking: Number(counts?.[1] ?? findings.filter(f => f.level === 'red').length),
    other: Number(counts?.[2] ?? findings.filter(f => f.level !== 'red').length),
    findings,
  }
}

// verify.md, last round: the verdict, the acceptance rows ticked, the e2e tally.
export const parseVerify = (md: string) => {
  const round = lastRound(md)
  if (round === null) return null
  const verdict = /^### Verdict:\s*(PASS|FAIL)/m.exec(round.body)?.[1] ?? null
  const ticked = (round.body.match(/^- \[x\]/gm) ?? []).length
  const rows = ticked + (round.body.match(/^- \[ \]/gm) ?? []).length
  const e2e = /(\d+) passed \/ (\d+) failed/.exec(round.body)
  return { n: round.n, verdict, ticked, rows, e2e: e2e === null ? null : { passed: Number(e2e[1]), failed: Number(e2e[2]) } }
}

// plan.md `### Open questions`: `- [ ]` blocks implementation, `- [x]` was answered.
export const parseOpenQuestions = (md: string) => {
  const at = md.search(/^### Open questions/m)
  if (at === -1) return { open: 0, total: 0 }
  const rest = md.slice(at).split('\n').slice(1)
  const end = rest.findIndex(l => /^#{2,3} /.test(l))
  const body = (end === -1 ? rest : rest.slice(0, end)).join('\n')
  const open = (body.match(/^- \[ \]/gm) ?? []).length
  return { open, total: open + (body.match(/^- \[x\]/gm) ?? []).length }
}

type Docs = { plan: string; fix: string; verify: string; review: string }

// What the current phase's gate is deciding, and the findings worth showing on the files.
export const gateOf = (phase: TicketPhase | null, docs: Docs): { gate: GatePart[]; findings: Finding[]; findingsFrom: string } => {
  const none = { gate: [], findings: [], findingsFrom: '' }
  if (phase === null) return none
  const fix = parseFixRound(docs.fix)
  // An open fix round is what Implement owes, whatever phase sent it back.
  const owed = fix !== null && fix.isOpen ? { findings: fix.findings, findingsFrom: `fix round ${fix.n}` } : null
  switch (phase.token) {
    case 'plan': {
      const q = parseOpenQuestions(docs.plan)
      if (q.total === 0) return none
      return {
        ...none,
        gate: q.open > 0
          ? [{ text: `${plural(q.open, 'open question')} block implementation`, level: 'red' }]
          : [{ text: `${plural(q.total, 'open question')} answered`, level: 'ok' }],
      }
    }
    case 'implement': {
      if (fix === null) return { ...none, gate: [{ text: 'first pass, from the plan', level: 'dim' }] }
      return {
        gate: [
          { text: `fix round ${fix.n}`, level: fix.isOpen ? 'amber' : 'ok' },
          { text: fix.from !== '' ? `from ${fix.from}` : '', level: 'dim' },
          { text: `${plural(fix.count, 'item')} ${fix.isOpen ? 'to do' : 'done'}`, level: fix.isOpen ? 'amber' : 'ok' },
        ].filter(p => p.text !== '') as GatePart[],
        // At the implement gate the round is already closed: its items are what the diff should answer.
        findings: fix.findings,
        findingsFrom: `fix round ${fix.n}${fix.isOpen ? '' : ' (done)'}`,
      }
    }
    case 'verify': {
      const v = parseVerify(docs.verify)
      if (v === null) return { ...none, ...owed }
      const level = v.verdict === 'PASS' ? 'ok' : v.verdict === 'FAIL' ? 'red' : 'dim'
      return {
        ...none,
        ...owed,
        gate: [
          { text: `verify round ${v.n}`, level: 'dim' },
          { text: v.verdict ?? 'running', level },
          ...(v.rows > 0 ? [{ text: `${v.ticked}/${v.rows} criteria`, level: v.ticked === v.rows ? 'ok' : 'amber' } as GatePart] : []),
          ...(v.e2e !== null ? [{ text: `e2e ${v.e2e.passed}/${v.e2e.passed + v.e2e.failed}`, level: v.e2e.failed === 0 ? 'ok' : 'amber' } as GatePart] : []),
        ],
      }
    }
    case 'review': {
      const r = parseReview(docs.review)
      if (r === null) return { ...none, ...owed }
      return {
        gate: [
          { text: `review round ${r.n}`, level: 'dim' },
          { text: `${r.blocking} blocking`, level: r.blocking > 0 ? 'red' : 'ok' },
          { text: `${r.other} non-blocking`, level: r.other > 0 ? 'amber' : 'ok' },
        ],
        findings: owed?.findings ?? r.findings,
        findingsFrom: owed?.findingsFrom ?? `review round ${r.n}`,
      }
    }
    default:
      return { ...none, ...owed }
  }
}
