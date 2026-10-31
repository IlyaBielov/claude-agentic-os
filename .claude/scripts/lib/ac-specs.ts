// ac-specs.ts — the unit spec files of every acceptance criterion, resolved from the spec map onto the
// worktree. Called by fe-check.sh `ac <n>` / `suite`; argv: <work dir> <worktree>.
//
// WHY: a criterion is "done" when the specs under it are green, so the implementer must be able to run
// exactly those — but the map's Target cell names a spec loosely (`x.store.spec.ts (store)`, `NEW …/x/
// x.component.spec.ts`, `same spec`). This resolves each one onto a real path once, with the same parser
// the gates use (lib/criteria.ts), so fe-check and ac-status
// agree on which spec proves which criterion.
//
// Output, one line per (criterion, spec file), tab-separated, criteria in the ticket's order:
//   AC<n>\t<path relative to the worktree>            resolved, and the file holds a block named after the scenario
//   AC<n>\t?<path>\t<scenario>                         the file exists, but no `describe('Scenario: <title>')` block
//                                                      names the scenario (agents/spec-author.md). A green file proves
//                                                      nothing about it — an older file's tests pass on main already —
//                                                      so fe-check counts it as not green and Implement's Red stage
//                                                      writes the block. A row whose Target cell says `existing` is a
//                                                      spec the plan reuses as it stands (`… (existing, green)`).
//   AC<n>\t!<name>\t<why>                              not resolvable: not written yet · ambiguous
//   own\t<path>                                        a unit row under no criterion (bare `own`)
//   own\t!<name>\t<why> · own\t?<path>\t<scenario>      the same row, not resolvable / a scenario without a test
// Exit 0; 2 with no spec map (REFUSED on the last line).
import { existsSync, readFileSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { specMap } from './criteria.ts'
import type { MapRow } from './criteria.ts'

const [dir = '', wt = ''] = process.argv.slice(2)
const read = (f: string) => { try { return readFileSync(`${dir}/${f}`, 'utf8') } catch { return '' } }
const map = specMap(read('scenarios.md'))
if (map.length === 0) { console.log('REFUSED: scenarios.md has no § Spec map rows'); process.exit(2) }

// every spec file the worktree holds — tracked and untracked (a spec-author's new file is not committed)
const git = (...args: string[]) => execFileSync('git', ['-C', wt, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
let all: string[] = []
try {
  all = [...new Set([...git('ls-files', '--', '*.spec.ts').split('\n'), ...git('ls-files', '--others', '--exclude-standard', '--', '*.spec.ts').split('\n')])]
    .filter(f => f !== '' && existsSync(`${wt}/${f}`))
} catch { console.log(`REFUSED: ${wt} is not a git worktree`); process.exit(2) }
const byBase = new Map<string, string[]>()
for (const f of all) {
  const base = f.slice(f.lastIndexOf('/') + 1)
  byBase.set(base, [...(byBase.get(base) ?? []), f])
}

// the Files column, for disambiguating a basename that exists in two folders
const filesOf = (row: MapRow): string[] => row.files.map(g => g.replace(/^\.\//, '').replace(/\*\*.*$|\*.*$/, '').replace(/\/+$/, ''))

type Hit = { path: string } | { miss: string; why: string }

// Does the spec file name this scenario? The spec-author names blocks after the scenario text
// (`describe('When …')` › `it('should …')`, agents/spec-author.md), so most of the scenario's own words
// (3+ letters, no stop words) appear in one block title — or, split across nested blocks, in the union of
// all titles. Judged by words, never by the exact string: a title is a sentence, the scenario a fragment.
const STOP = new Set(['the', 'and', 'with', 'its', 'for', 'from', 'into', 'under', 'that', 'this', 'are', 'not', 'own', 'when', 'then', 'given', 'should', 'does', 'has', 'have', 'after', 'before', 'only', 'still'])
const wordsOf = (text: string) => new Set(text.toLowerCase().replace(/\([^)]*\)/g, ' ').split(/[^\p{L}\p{N}]+/u).filter(w => w.length >= 3 && !STOP.has(w)))
const titleCache = new Map<string, { raw: string[]; each: Set<string>[]; all: Set<string> }>()
const titlesOf = (path: string) => {
  let t = titleCache.get(path)
  if (t === undefined) {
    const src = (() => { try { return readFileSync(`${wt}/${path}`, 'utf8') } catch { return '' } })()
    // a `.skip` / `.todo` block runs nothing: it names no scenario
    const raw = [...src.matchAll(/\b(?:describe|it|test)(\.(?:each|only|skip|todo))?\s*\(\s*(['"`])((?:\\.|(?!\2)[^\\])*)\2/g)]
      .filter(m => m[1] !== '.skip' && m[1] !== '.todo').map(m => m[3] ?? '')
    const each = raw.map(wordsOf)
    t = { raw, each, all: new Set(each.flatMap(w => [...w])) }
    titleCache.set(path, t)
  }
  return t
}
// A scenario has its test only when a `describe('Scenario: <title>')` block names it — exactly, or by 80 % of its
// words (punctuation and a shortened title). Prose in specs.red.md and free test titles prove nothing: an existing
// spec file whose tests already pass on main would otherwise «certify» a scenario nobody wrote a test for.
const norm = (t: string) => t.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ' ').trim()
// `(existing, green)` / `(existing, unchanged)` — the planner's marker for a test main already has; a bare
// «existing» elsewhere in the cell («a new `it`, existing ones untouched») is no marker
const reused = (row: MapRow) => /\(existing\b/i.test(row.targetCell)
// a negation flips the scenario: «shown» and «not shown» share 80 % of their words, never one block
const NEG = /(?:^|\s)(?:not|no|never|without|ні|не|без|жодн\p{L}*)(?:\s|$)/iu
// one Scenario block stands for ONE row: the first scenario that matched it claims it (an exact title wins)
const claimed = new Map<string, string>()
// a plan written before 2026-10-18 (its specs predate the `Scenario:` naming rule): a spec file with no `Scenario:`
// block at all decides by file — its titles are free sentences (ISTL-7706). Newer plans: the block or nothing.
const planAt = (() => { try { return [...readFileSync(`${dir}/state.md`, 'utf8').matchAll(/^plan done: (\S+)/gm)].pop()?.[1] ?? '' } catch { return '' } })()
const legacy = planAt === '' || planAt < '2026-10-18'
const namesScenario = (path: string, scenario: string, row: MapRow): boolean => {
  if (reused(row)) return true
  const all = titlesOf(path).raw
  if (legacy && !all.some(t => /^\s*scenario\s*:/i.test(t))) return true
  const blocks = all.filter(t => /^\s*scenario\s*:/i.test(t)).map(t => norm(t.replace(/^\s*scenario\s*:\s*/i, '')))
  const free = (b: string) => { const c = claimed.get(`${path}\t${b}`); return c === undefined || c === norm(scenario) }
  const take = (b: string) => { claimed.set(`${path}\t${b}`, norm(scenario)); return true }
  const exact = blocks.find(b => b === norm(scenario))
  if (exact !== undefined) return free(exact) && take(exact)
  const want = wordsOf(scenario)
  const fuzzy = want.size >= 2 ? blocks.find(b => {
    // a block that IS another row's exact title belongs to that row, whatever the map order
    if (NEG.test(` ${norm(scenario)} `) !== NEG.test(` ${b} `) || blocks.includes(norm(scenario)) || exactTitles.has(b)) return false
    const have = wordsOf(b)
    return [...want].filter(w => have.has(w)).length / want.size >= 0.8 && free(b)
  }) : undefined
  return fuzzy !== undefined && take(fuzzy)
}
const resolve = (row: MapRow): Hit | null => {
  // the Target cell as the parser kept it (basename only) is not enough: re-read the row's cell for a path
  const token = row.targetCell.replace(/`/g, ' ').match(/[\w@./-]+\.spec\.ts\b/g)?.sort((a, b) => b.length - a.length)[0]
  if (token === undefined) return null
  const clean = token.replace(/^(?:\.\/|…\/)+/, '')
  if (clean.includes('/') && existsSync(`${wt}/${clean}`)) return { path: clean }
  const base = clean.slice(clean.lastIndexOf('/') + 1)
  const hits = byBase.get(base) ?? []
  if (hits.length === 1) return { path: hits[0] as string }
  if (hits.length === 0) return { miss: clean, why: 'not in the worktree — the spec is not written yet' }
  const dirs = filesOf(row)
  const narrowed = hits.filter(h => dirs.some(d => d !== '' && h.startsWith(d)))
  if (narrowed.length === 1) return { path: narrowed[0] as string }
  return { miss: clean, why: `ambiguous: ${hits.join(', ')} — name the path in the Target cell` }
}

// every unit row's own title — the fuzzy pass never hands one of them to another row
const exactTitles = new Set(map.filter(r => r.route === 'unit').map(r => norm(r.name.slice(r.name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').trim())))
// `same spec` → the last earlier unit row's file
let lastUnit: Hit | null = null
const out: string[] = []
const seen = new Set<string>()
// a MODIFIED row is a test whose expectation the plan changes: owed until its spec file moved since the round's
// base — the plan's first implement base (work/<KEY>/implement-base, the last `r<N>+` line; a fix round's own base
// would re-owe a row an earlier round of the same plan already rewrote), so Red rewrites it before Green (L-109)
const bases = read('implement-base').trim().split('\n').filter(l => l !== '')
const baseTree = ([...bases].reverse().find(l => /\+$/.test(l)) ?? bases.at(-1) ?? '').split(' ')[1] ?? ''
const untouched = (p: string) => {
  if (baseTree === '') return false
  try { execFileSync('git', ['-C', wt, 'diff', '--quiet', baseTree, '--', p]); return true } catch { return false }
}
const emit = (key: string, hit: Hit, scenario: string, row: MapRow) => {
  const modified = 'path' in hit && /\bMODIFIED\b/.test(row.targetCell) && untouched(hit.path)
  const line = !('path' in hit) ? `${key}\t!${hit.miss}\t${hit.why}`
    : !modified && namesScenario(hit.path, scenario, row) ? `${key}\t${hit.path}`
    : `${key}\t?${hit.path}\t${scenario}${modified ? ' — MODIFIED: rewrite its assertions to the Assert cell' : ''}`
  if (!seen.has(line)) { seen.add(line); out.push(line) }
}
const scenarioOf = (row: MapRow) => row.name.slice(row.name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').trim()
// AC_SPECS_HEADLINE_ONLY=1 (fe-check.sh, while an EPOCHS=1 round's epochs run — os-rebuild 4.8): only the ★ unit rows
// count; the rest are written after Green and judged once the epochs are squashed
const headlineOnly = process.env.AC_SPECS_HEADLINE_ONLY === '1'
for (const row of map) {
  if (row.route !== 'unit') continue
  if (headlineOnly && !row.headline) continue
  // a unit row with no spec path (or a `same spec` with nothing before it) is a row WITHOUT a test, never silence:
  // dropped, its criterion would read as having no unit rows at all
  const hit: Hit = (/^\s*same\b/i.test(row.targetCell) ? lastUnit : resolve(row)) ?? { miss: scenarioOf(row), why: 'no spec path in the Target cell' }
  lastUnit = hit
  const keys = row.parents.length > 0 ? row.parents.map(n => `AC${n}`) : ['own']
  for (const k of keys) emit(k, hit, scenarioOf(row), row)
}
// an open fix round's item is tested where its bug lives: the sibling spec of every file it names belongs to its
// criterion, spec map or not (L-042 — ISTL-7708's regression tests sat outside AC5's map, red-proof saw none)
const fix = read('fix-list.md')
const openRound = fix.split(/^## round /m).pop() ?? ''
if (fix !== '' && !/^closed:/m.test(openRound)) {
  // one item = its `- AC<n> · …` line plus the indented sub-lines under it
  for (const m of openRound.matchAll(/^- (AC\d+) · (.*)((?:\n[ \t]+.*)*)/gm)) {
    // a missing sibling spec is a test still to write ONLY when the item asks for one (a `red-spec:` /
    // `failing-input` sub-line): a padding fix in a .scss, or a critic gap, is no unit test, and a `!` line
    // would hold `ac <n>` red for good (1220 of 1296 components have no sibling spec)
    // (`failing-input-waived` is no ask — the same rule as implement-flow's isRegressItem)
    const asks = /^[ \t]+- (?:red-spec:|failing-input(?![-\w]))/m.test(m[3] ?? '')
    // the item's anchor (its first file) is where the bug lives; files named in the `fix:` prose are not
    const f = /`(?:[\w./-]*\/)?([\w.-]+?)(\.spec)?\.(?:html|scss|ts)(?::\d+)?`/.exec(m[2] ?? '')
    if (!f) continue
    const base = `${f[1]}.spec.ts`
    const hits = byBase.get(base) ?? []
    // no sibling spec: the test goes into the criterion's spec-map file (implement-flow's Red prompt) — a `!` line
    // only when the criterion has none, else `ac <n>` would wait for a file nobody is told to write
    const hasSpec = out.some(l => l.startsWith(`${m[1]}\t`) && !/\t[!?]/.test(l))
    const line = hits.length === 1 ? `${m[1]}\t${hits[0]}` : asks && !hasSpec ? `${m[1]}\t!${base}\tfix-round regression test — not written yet` : ''
    if (line && !seen.has(line)) { seen.add(line); out.push(line) }
  }
}
// the ticket's order: AC1's lines, AC2's, …, then own
const num = (l: string) => (l.startsWith('own') ? Number.MAX_SAFE_INTEGER : Number(/^AC(\d+)/.exec(l)?.[1] ?? 0))
out.sort((a, b) => num(a) - num(b))   // stable: rows keep the map's order within a criterion
for (const l of out) console.log(l)
