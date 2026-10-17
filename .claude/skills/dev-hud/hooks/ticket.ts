import type { Finding, GatePart, SpecMark, TicketPhase } from '../types'

// Reads a ticket's work/<KEY>/ artifacts the way statusline.sh does, so the pane
// and the status line never disagree about a ticket's phase or its 🔒.

// Board order; `analyze` is a sub-step of Plan: its done shows Plan in flight (never 🔒).
const RANK: Record<string, number> = {
  research: 1, workspace: 2, plan: 3, certify: 4, implement: 5,
  review: 6, check: 7, verify: 8, ship: 9, 'report-back': 10, merge: 11, retro: 12,
}
const LABEL: Record<string, string> = {
  research: 'Дослідження', workspace: 'Середовище', plan: 'План', certify: 'Специ', implement: 'Реалізація',
  review: "Рев'ю", check: 'Лінт і тести', verify: 'Перевірка', ship: 'Коміт і PR', 'report-back': 'FE-Impact', merge: 'Мерж', retro: 'Ретро',
}
const TOKENS = new Set([...Object.keys(RANK), 'analyze'])
const GATED = new Set(['research', 'plan', 'certify', 'implement', 'review', 'check', 'verify', 'ship', 'report-back', 'merge', 'retro'])
// Research's gate is conditional (only on signals), so the status line never paints it 🔒.
const LOCKED = new Set([...GATED].filter(t => t !== 'research'))
const BOARD = new Set(['plan', 'certify', 'implement', 'review', 'check', 'verify', 'ship', 'report-back', 'merge', 'retro'])
// ship / merge: the human OKs the outward action before it reports done.
const PRE = new Set(['ship', 'merge'])

// The round semantics of scripts/lib/state-machine.awk, ported: a `<t> done` opens a
// round, `<t> gate: approved` pairs with it, a board phase's done/skip closes every
// later round (a loop-back). The current phase is the LAST token line,
// a `<t> started` included; `spec-sync done` is a token line too, so a later one moves past it.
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
  for (const line of stateMd.split('\n')) {
    const lower = line.trim().toLowerCase()
    if (lower === '' || lower.startsWith('#') || lower.startsWith('note:')) continue
    if (lower.startsWith('spec-sync done')) { cur = 'spec-sync'; kind = 'done'; continue }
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
  if (cur === 'spec-sync') return { token: 'spec-sync', label: 'Синхронізовано', step: 13, isGate: false }
  if (cur === '') return null
  const isGate = kind === 'done' && LOCKED.has(cur) && open.get(cur) === true && paired.get(cur) !== true && held.get(cur) !== true
  return { token: cur, label: LABEL[cur] ?? cur, step: RANK[cur] ?? 0, isGate }
}

// `# ISTL-7700 — [Refactor&Optimization] Third-party CSS …` → `Third-party CSS …`
// (the bracketed tags go, as on the status line).
export const parseTitle = (ticketMd: string, key: string): string => {
  const line = ticketMd.split('\n').find(l => l.startsWith(`# ${key}`)) ?? ''
  return line.slice(2 + key.length).replace(/^\s*[—–-]\s*/, '').replace(/\[[^\]]*\]/g, '').replace(/\s{2,}/g, ' ').trim()
}

const CYRILLIC = /[Ѐ-ӿ]/

// The ticket in Ukrainian, as jira-ticket wrote it in research.md § digest: the `title:` line and the
// `- Критерії приймання:` row, one item per criterion — `1) …` · `2) …` by the ticket's numbers (older
// digests: `(1) …`, or `1) … 2) …` after a full stop), or items in the ticket's order. A numbering that
// does not run 1, 2, 3… is a number inside the text, not a list. Nothing is translated here: a text the
// digest lacks stays as the ticket has it.
export const digestUk = (researchMd: string): { title: string; acs: Map<number, string>; ordered: string[] } => {
  const at = researchMd.search(/^## section: digest\s*$/m)
  const digest = at === -1 ? '' : (researchMd.slice(at).split(/\n(?=## section: )/)[0] ?? '')
  const title = /^title:\s*(.+)$/m.exec(digest)?.[1]?.trim() ?? ''
  const row = /^\s*-\s*Критерії приймання:\s*(.+)$/m.exec(digest)?.[1] ?? ''
  const acs = new Map<number, string>()
  const found = [...row.matchAll(/(?:^|\s·\s|(?<=[.;])\s+)\(?(\d+)\)\s+/g)]
  const heads = found.every((m, i) => Number(m[1]) === i + 1) ? found : []
  heads.forEach((m, i) => {
    const end = heads[i + 1]?.index ?? row.length
    const text = row.slice((m.index ?? 0) + m[0].length, end).trim()
    if (CYRILLIC.test(text)) acs.set(Number(m[1]), text)
  })
  const ordered = heads.length > 0 ? [] : row.split(/\s·\s/).map(t => t.trim()).filter(t => CYRILLIC.test(t))
  return { title: CYRILLIC.test(title) ? title : '', acs, ordered }
}

const EXT = '(?:ts|tsx|js|mjs|html|scss|css|json)'
const PATH_RE = new RegExp(`[\\w.@/-]+\\.${EXT}\\b`, 'g')
// A quoted path of any kind (`a/b/c.js.map`, `img/x.png:4`): the plan names assets too, by a bare
// name as well (`logo.png`); the fix list and the scenarios only by a path.
const ANY_RE = /`(\/?[\w.@-]+(?:\/[\w.@-]+)+\.\w+)(?::[\d,–-]+)?`/g
const ANY_NAME_RE = /`(\/?[\w.@-]+(?:\/[\w.@-]+)*\.\w+)(?::[\d,–-]+)?`/g
// A quoted folder, `a/b/` or a glob `a/b/**`.
const DIR_RE = /`(\/?(?:…\/|\.\.\.\/)?[\w.@-]+(?:\/[\w.@-]+)*\/)(?:\*{1,2})?`/g
// Sections that argue about the change rather than name its files.
const NOT_SCOPE = new Set(['Decisions', 'Risks', 'Measurement', 'Open', 'Brief', 'Index'])
// A line naming what must stay as it is.
const KEEP_RE = /untouched|keep-list/i

// `/abs/.worktrees/ISTL-1/src/a.ts` and `/src/a.ts` name the repo's `src/a.ts`.
const repoPath = (t: string) => t.replace(/^.*\/\.worktrees\/[^/]+\//, '').replace(/^\/+/, '')

const pathsIn = (raw: string, any = ANY_RE): string[] => {
  const text = raw
    // `x.component.{ts,scss}` · `x.component.ts|.html` · `x.component.ts` + `.scss`: one path per extension
    .replace(/([\w.@/-]+)\.\{([\w.,]+)\}/g, (_m, stem: string, exts: string) => exts.split(',').map(x => `${stem}.${x}`).join(' '))
    .replace(new RegExp(`([\\w.@/-]+)\\.(${EXT})((?:\\|\\.${EXT})+)`, 'g'), (_m, stem: string, ext: string, more: string) =>
      [`${stem}.${ext}`, ...more.split('|').filter(x => x !== '').map(x => `${stem}${x}`)].join(' '))
    .replace(new RegExp(`([\\w.@/-]+)\\.(${EXT})\` \\+ \`\\.(${EXT})\``, 'g'), (_m, stem: string, a: string, b: string) => `${stem}.${a} ${stem}.${b}`)
  const files = [...(text.match(PATH_RE) ?? []), ...[...text.matchAll(any)].map(m => m[1] ?? '')]
  const dirs = [...text.matchAll(DIR_RE)].map(m => (m[1] ?? '').replace(/^(\/?)(?:…|\.\.\.)\//, '$1'))
  return [...files, ...dirs].map(repoPath).filter(t => t !== '')
}

// Every file and folder the plan's scope names: plan.md up to its Brief (not
// Decisions / Risks / Measurement / Open questions, not a "Files to read"
// context line), plus whatever the open fix round and the scenarios' spec map
// name. Folders come back with a trailing '/'. What the plan's Out of scope list or an
// untouched / keep-list line names comes back as `!path`: it cuts into a planned folder.
export const scopeTokens = (planMd: string, others: readonly string[]): string[] => {
  const kept: string[] = []
  const barred: string[] = []
  let isIn = true
  let isOut = false
  let outIndent = -1
  for (const line of planMd.split('\n')) {
    const h = /^#{2,3}\s+(.*)$/.exec(line)
    if (h !== null) {
      const title = h[1] ?? ''
      isIn = /^Plan:/.test(title) || !NOT_SCOPE.has(/^\w+/.exec(title)?.[0] ?? '')
      isOut = /^out of scope/i.test(title)
      outIndent = -1
      continue
    }
    if (!isIn || line.trim() === '' || /^\s*-\s*Files to read/i.test(line)) continue
    const indent = /^\s*/.exec(line)?.[0].length ?? 0
    // `- Out of scope:` and every line indented under it.
    if (outIndent >= 0 && indent > outIndent) { barred.push(line); continue }
    outIndent = -1
    const out = /^(\s*)(?:[-*]|\d+[.)])\s+(?:\*\*)?out of scope/i.exec(line)
    if (out !== null) outIndent = out[1]?.length ?? 0
    if (out !== null || isOut || KEEP_RE.test(line)) barred.push(line)
    else kept.push(line)
  }
  return [...new Set([
    ...pathsIn(kept.join('\n'), ANY_NAME_RE),
    ...pathsIn(others.join('\n')),
    ...pathsIn(barred.join('\n'), ANY_NAME_RE).map(t => `!${t}`),
  ])]
}

const baseOf = (p: string) => p.slice(p.lastIndexOf('/') + 1)
const dirOf = (p: string) => p.slice(0, Math.max(0, p.lastIndexOf('/')))

// An Angular unit: chat.module.ts names chat.component.html beside it (the plan
// says "module imports + tag"; the tag lives in the template).
const unitOf = (p: string) => /^(.+)\.(?:component|module)\.(?:ts|html|scss|css)$/.exec(baseOf(p))?.[1] ?? null

const named = (p: string, t: string) => !t.endsWith('/') && (t.includes('/') ? p === t || p.endsWith(`/${t}`) : baseOf(p) === t)
const inside = (p: string, t: string) => t.endsWith('/') && `/${dirOf(p)}/`.includes(`/${t}`)

// A full path, a path tail, a bare file name, a folder, or the same Angular unit
// the plan names. A spec counts as planned when the file it covers is. A barred
// path only cuts into a folder, and only a narrower one than the planned folder:
// a file the plan names itself stays planned.
export const isPlanned = (path: string, tokens: readonly string[]): boolean => {
  const yes = tokens.filter(t => !t.startsWith('!'))
  const no = tokens.filter(t => t.startsWith('!')).map(t => t.slice(1))
  const hit = (p: string) => {
    if (yes.some(t => named(p, t))) return true
    const unit = unitOf(p)
    if (unit !== null && yes.some(t => unitOf(t) === unit && (!t.includes('/') || dirOf(p).endsWith(dirOf(t))))) return true
    if (no.some(t => named(p, t))) return false
    const deepest = (ts: string[]) => Math.max(-1, ...ts.filter(t => inside(p, t)).map(t => t.length))
    const planned = deepest(yes)
    return planned >= 0 && deepest(no) < planned
  }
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

// `.worktrees/.ports`: `ISTL-7746=4204`
export const parsePort = (ports: string, key: string): number | null => {
  const m = new RegExp(`^${key}=(\\d+)$`, 'm').exec(ports)
  return m ? Number(m[1]) : null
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

import { uk } from './words'


// The quoted path wins (`src/a.component.ts:111`); else the first bare `path.ext[:line]` of a source kind.
const QUOTED_RE = /`([^`\s:]+\.[a-z]+)(?![\w.{])(?::(\d+))?[^`]*`/
const BARE_RE = new RegExp(`(?:^|[\\s(«])([\\w@][\\w.@/-]*\\.${EXT})(?!\\w)(?::(\\d+))?`)
// An item's own dot, else the heading's: 🔴 must fix · 🟡 🟠 should · 🟣 🔵 🟤 pre-existing or FYI.
const DOT: Record<string, Finding['level']> = { '🔴': 'red', '🟠': 'amber', '🟡': 'amber', '🟣': 'dim', '🔵': 'dim', '🟤': 'dim' }
const ITEM_RE = /^(?:- |\d+[.)] |(?=🔴|🟠|🟡|🟣|🔵|🟤))\s*(🔴|🟠|🟡|🟣|🔵|🟤)?/u

// The first ` — ` outside brackets and code: the one that splits an item's title from its text.
const topDash = (s: string): number => {
  let depth = 0
  let isCode = false
  for (let i = 0; i < s.length; i++) {
    const c = s[i]
    if (c === '`') isCode = !isCode
    else if (isCode) continue
    else if (c === '(') depth++
    else if (c === ')') depth = Math.max(0, depth - 1)
    else if (depth === 0 && s.startsWith(' — ', i)) return i
  }
  return -1
}

// `- 🟡 dim · \`src/a.ts:111\` — text` · `- FAILED · … · \`src/b.scss\` — text` ·
// `- a.spec.ts:376 — text` · `🟠 1. Title — a.component.scss:54-58 (why)`: the text is what the
// dash leads to, or the title before it when the path comes after.
const findingOf = (item: string, level: Finding['level']): Finding | null => {
  const m = QUOTED_RE.exec(item) ?? BARE_RE.exec(item)
  if (m === null) return null
  const at = m.index + m[0].indexOf(m[1] ?? '')
  const dash = topDash(item)
  const text = dash === -1 ? item.slice(m.index + m[0].length).replace(/^[-–]\d+/, '')
    : dash < at ? item.slice(0, dash).replace(/^(?:- )?\s*(?:🔴|🟠|🟡|🟣|🔵|🟤)?\s*(?:\d+[.)]\s*)?/u, '')
    : item.slice(dash + 3)
  return { path: m[1] ?? '', line: m[2] === undefined ? null : Number(m[2]), level, text: text.trim() }
}

// fix-list.md: a round stays open until its `closed:` line.
export const parseFixRound = (md: string) => {
  const round = lastRound(md)
  if (round === null) return null
  const items = round.body.split('\n').filter(l => /^(?:- |\d+[.)] )/.test(l) && !/^- done-by/.test(l))
  return {
    n: round.n,
    from: /from (\S+)/.exec(round.head)?.[1] ?? '',
    isOpen: !/^closed:/m.test(round.body),
    count: items.length,
    findings: items
      .map(l => findingOf(l, /^- FAILED/.test(l) ? 'red' : DOT[ITEM_RE.exec(l)?.[1] ?? ''] ?? 'amber'))
      .filter((f): f is Finding => f !== null),
  }
}

// A heading's level: its dot, else its words. Sections that only report what is fine name no findings.
const headingLevel = (title: string): Finding['level'] | null => {
  if (/\b(?:clean|verified)\b/i.test(title)) return null
  const dot = DOT[/^(\S+)/.exec(title)?.[1] ?? '']
  if (dot !== undefined) return dot
  if (/pre-existing/i.test(title)) return 'dim'
  if (/non-blocking|\bnits?\b|should/i.test(title)) return 'amber'
  return /blocking|must/i.test(title) ? 'red' : 'dim'
}

// review.md, last round: `… · 1 blocking / 25 non-blocking …` and one item per finding — a
// `- ` bullet, a `🟠 1.` paragraph — its level from its own dot, else the heading above it.
// A head without the tally: counted from the findings.
export const parseReview = (md: string) => {
  const round = lastRound(md)
  if (round === null) return null
  const counts = /(\d+) blocking \/ (\d+) non-blocking/.exec(round.head)
  const findings: Finding[] = []
  let level: Finding['level'] | null = 'amber'
  for (const line of round.body.split('\n')) {
    const h = /^#{3,4}\s+(.*)$/.exec(line)
    if (h !== null) { level = headingLevel(h[1] ?? ''); continue }
    const item = ITEM_RE.exec(line)
    if (item === null || level === null) continue
    const f = findingOf(line, DOT[item[1] ?? ''] ?? level)
    if (f !== null) findings.push(f)
  }
  return {
    n: round.n,
    blocking: Number(counts?.[1] ?? findings.filter(f => f.level === 'red').length),
    other: Number(counts?.[2] ?? findings.filter(f => f.level !== 'red').length),
    findings,
  }
}

// verify.md, last round: the verdict (`### Verdict (round 2): PASS …` · `### Verdict: PARTIAL-PASS — 7/8`),
// the acceptance rows ticked, the e2e tally.
export const parseVerify = (md: string) => {
  const round = lastRound(md)
  if (round === null) return null
  const verdict = /^### Verdict[^:\n]*:\s*(PARTIAL-PASS|PASS|FAIL|PARTIAL)/m.exec(round.body)?.[1] ?? null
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
  const owed = fix !== null && fix.isOpen ? { findings: fix.findings, findingsFrom: `раунд виправлень ${fix.n}` } : null
  switch (phase.token) {
    case 'plan': {
      const q = parseOpenQuestions(docs.plan)
      if (q.total === 0) return none
      return {
        ...none,
        gate: q.open > 0
          ? [{ text: `${uk(q.open, 'відкрите питання', 'відкриті питання', 'відкритих питань')} блокує реалізацію`, level: 'red' }]
          : [{ text: `${uk(q.total, 'питання', 'питання', 'питань')} з відповіддю`, level: 'ok' }],
      }
    }
    case 'implement': {
      if (fix === null) return { ...none, gate: [{ text: 'перший прохід, за планом', level: 'dim' }] }
      return {
        gate: [
          { text: `раунд виправлень ${fix.n}`, level: fix.isOpen ? 'amber' : 'ok' },
          { text: fix.from !== '' ? `з ${fix.from}` : '', level: 'dim' },
          { text: `${uk(fix.count, 'пункт', 'пункти', 'пунктів')} ${fix.isOpen ? 'до виправлення' : 'виправлено'}`, level: fix.isOpen ? 'amber' : 'ok' },
        ].filter(p => p.text !== '') as GatePart[],
        // At the implement gate the round is already closed: its items are what the diff should answer.
        findings: fix.findings,
        findingsFrom: `раунд виправлень ${fix.n}${fix.isOpen ? '' : ', виправлено'}`,
      }
    }
    case 'verify': {
      const v = parseVerify(docs.verify)
      if (v === null) return { ...none, ...owed }
      const level = v.verdict === 'PASS' ? 'ok' : v.verdict === 'FAIL' ? 'red' : v.verdict === null ? 'dim' : 'amber'
      return {
        ...none,
        ...owed,
        gate: [
          { text: `перевірка, раунд ${v.n}`, level: 'dim' },
          { text: v.verdict ?? 'триває', level },
          ...(v.rows > 0 ? [{ text: `${v.ticked} з ${v.rows} критеріїв`, level: v.ticked === v.rows ? 'ok' : 'amber' } as GatePart] : []),
          ...(v.e2e !== null ? [{ text: `e2e ${v.e2e.passed}/${v.e2e.passed + v.e2e.failed}`, level: v.e2e.failed === 0 ? 'ok' : 'amber' } as GatePart] : []),
        ],
      }
    }
    case 'review': {
      const r = parseReview(docs.review)
      if (r === null) return { ...none, ...owed }
      return {
        gate: [
          { text: `рев'ю, раунд ${r.n}`, level: 'dim' },
          { text: uk(r.blocking, 'блокуючий', 'блокуючі', 'блокуючих'), level: r.blocking > 0 ? 'red' : 'ok' },
          { text: uk(r.other, 'неблокуючий', 'неблокуючі', 'неблокуючих'), level: r.other > 0 ? 'amber' : 'ok' },
        ],
        findings: owed?.findings ?? r.findings,
        findingsFrom: owed?.findingsFrom ?? `рев'ю, раунд ${r.n}`,
      }
    }
    default:
      return { ...none, ...owed }
  }
}
