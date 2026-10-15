// ac-specs.ts — the unit spec files of every acceptance criterion, resolved from the spec map onto the
// worktree. Called by fe-check.sh `ac <n>` / `suite`; argv: <work dir> <worktree>.
//
// WHY: a criterion is "done" when the specs under it are green, so the implementer must be able to run
// exactly those — but the map's Target cell names a spec loosely (`x.store.spec.ts (store)`, `NEW …/x/
// x.component.spec.ts`, `same spec`). This resolves each one onto a real path once, with the same parser
// the pane and the gates use (skills/dev-hud/hooks/criteria.ts), so fe-check, ac-status and the HUD
// agree on which spec proves which criterion.
//
// Output, one line per (criterion, spec file), tab-separated, criteria in the ticket's order:
//   AC<n>\t<path relative to the worktree>            resolved, and the file holds a block named after the scenario
//   AC<n>\t?<path>\t<scenario>                         the file exists, but the scenario was never certified: it is
//                                                      not in specs.red.md (the Specs step never saw it — a row added
//                                                      at a gate or in a fix round) and no describe/it/test names it
//                                                      (`describe('Scenario: <title>')`, agents/spec-author.md). A
//                                                      green file proves nothing about it, so fe-check counts it as
//                                                      not green. Judged only in a file that names its scenarios (at
//                                                      least one `Scenario:` block); older files decide by file.
//   AC<n>\t!<name>\t<why>                              not resolvable: not written yet · ambiguous
//   own\t<path>                                        a unit row under no criterion (bare `own`)
// Exit 0; 2 with no spec map (REFUSED on the last line).
import { existsSync, readFileSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { specMap } from '../../skills/dev-hud/hooks/criteria.ts'
import type { MapRow } from '../../skills/dev-hud/hooks/criteria.ts'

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
    const raw = [...src.matchAll(/\b(?:describe|it|test)(?:\.(?:each|only|skip|todo))?\s*\(\s*(['"`])((?:\\.|(?!\1)[^\\])*)\1/g)].map(m => m[2] ?? '')
    const each = raw.map(wordsOf)
    t = { raw, each, all: new Set(each.flatMap(w => [...w])) }
    titleCache.set(path, t)
  }
  return t
}
// specs.red.md lists every scenario the Specs step certified, title verbatim (skills/dev-specs/SKILL.md): a row it
// names has its RED spec whatever the block is called — only a row it lacks is judged by the file's titles
const redMd = read('specs.red.md')
const norm = (t: string) => t.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ' ').trim()
const redNorm = norm(redMd)
const redLines = redMd.split('\n').map(wordsOf)
const certified = (scenario: string): boolean => {
  if (redMd === '') return true   // certify skipped or an older ticket: nothing to compare with, the file decides
  const key = norm(scenario)
  if (key !== '' && redNorm.includes(key)) return true
  const want = wordsOf(scenario)
  return want.size >= 2 && redLines.some(have => [...want].filter(w => have.has(w)).length / want.size >= 0.8)
}
const namesScenario = (path: string, scenario: string): boolean => {
  if (certified(scenario)) return true
  const want = wordsOf(scenario)
  if (want.size < 2) return true   // too few words to judge: never a false «missing»
  const { raw, each, all } = titlesOf(path)
  // a file written before the naming rule (no `Scenario:` block at all) cannot be judged scenario by scenario:
  // its titles are free sentences (ISTL-7706: «When two callers subscribe…» for «Concurrent consumers share one
  // request»), so the file decides — the check bites only where the specs name their scenarios
  if (!raw.some(t => /^\s*scenario\s*:/i.test(t))) return true
  // the exact form first: `describe('Scenario: <title>')` / `it('<title>')`
  if (raw.some(t => norm(t) === norm(scenario) || norm(t) === `scenario ${norm(scenario)}`)) return true
  const share = (have: Set<string>) => [...want].filter(w => have.has(w)).length
  if (each.some(have => { const n = share(have); return n >= 2 && n / want.size >= 0.5 })) return true
  return share(all) / want.size >= 0.75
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

// `same spec` → the last earlier unit row's file
let lastUnit: Hit | null = null
const out: string[] = []
const seen = new Set<string>()
const emit = (key: string, hit: Hit, scenario: string) => {
  const line = !('path' in hit) ? `${key}\t!${hit.miss}\t${hit.why}`
    : namesScenario(hit.path, scenario) ? `${key}\t${hit.path}` : `${key}\t?${hit.path}\t${scenario}`
  if (!seen.has(line)) { seen.add(line); out.push(line) }
}
const scenarioOf = (row: MapRow) => row.name.slice(row.name.lastIndexOf(' · ') + 1).replace(/^·\s*/, '').trim()
for (const row of map) {
  if (row.route !== 'unit') continue
  const hit = /^\s*same\b/i.test(row.targetCell) ? lastUnit : resolve(row)
  if (hit === null) continue
  lastUnit = hit
  const keys = row.parents.length > 0 ? row.parents.map(n => `AC${n}`) : ['own']
  for (const k of keys) emit(k, hit, scenarioOf(row))
}
// the ticket's order: AC1's lines, AC2's, …, then own
const num = (l: string) => (l.startsWith('own') ? Number.MAX_SAFE_INTEGER : Number(/^AC(\d+)/.exec(l)?.[1] ?? 0))
out.sort((a, b) => num(a) - num(b))   // stable: rows keep the map's order within a criterion
for (const l of out) console.log(l)
