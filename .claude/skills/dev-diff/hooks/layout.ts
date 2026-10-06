import type { DiffFile } from '../types'

// Lockfiles and build output: real changes, rarely worth reading line by line.
const NOISE_RE =
  /(^|\/)(package-lock\.json|npm-shrinkwrap\.json|yarn\.lock|pnpm-lock\.yaml)$|(^|\/)(dist|build|coverage)\/|\.min\.(js|css)$|\.snap$|\.map$/

export const isNoise = (path: string) => NOISE_RE.test(path)

// Lines touched above which a file is flagged in the list.
export const LARGE = 1000

export const isLarge = (f: DiffFile) => f.added + f.removed > LARGE

export type Group = { dir: string; files: DiffFile[] }

/** The group of files at the repo root while the rest share a deeper prefix. */
export const ROOT = '~root'

export type Layout = {
  /** Directory every listed (non-noise) file shares, `src/app/` style, or ''. */
  prefix: string
  groups: Group[]
  noise: DiffFile[]
  /** Every path in display order: groups first, noise last. */
  order: string[]
}

const dirOf = (path: string) => (path.includes('/') ? path.slice(0, path.lastIndexOf('/')) : '')

export const baseName = (path: string) => path.slice(path.lastIndexOf('/') + 1)

export const commonDir = (paths: readonly string[]) => {
  const first = paths[0]
  if (first === undefined) return ''
  let segs = dirOf(first).split('/').filter(s => s !== '')
  for (const path of paths.slice(1)) {
    const other = dirOf(path).split('/')
    let k = 0
    while (k < segs.length && segs[k] === other[k]) k++
    segs = segs.slice(0, k)
  }
  return segs.length === 0 ? '' : `${segs.join('/')}/`
}

export const layoutFiles = (files: readonly DiffFile[]): Layout => {
  const listed = files.filter(f => !isNoise(f.path))
  const noise = files.filter(f => isNoise(f.path))
  // Root files (package.json) would otherwise cut the shared prefix to nothing.
  const prefix = commonDir(listed.map(f => f.path).filter(p => p.includes('/')))
  const byDir = new Map<string, DiffFile[]>()
  for (const f of [...listed].sort((a, b) => a.path.localeCompare(b.path))) {
    const dir = f.path.startsWith(prefix) ? dirOf(f.path.slice(prefix.length)) : prefix === '' ? '' : ROOT
    byDir.set(dir, [...(byDir.get(dir) ?? []), f])
  }
  const rank = (dir: string) => (dir === ROOT ? 0 : dir === '' ? 1 : 2)
  const groups = [...byDir.entries()]
    .sort(([a], [b]) => rank(a) - rank(b) || a.localeCompare(b))
    .map(([dir, list]) => ({ dir, files: list }))
  const order = [...groups.flatMap(g => g.files), ...noise].map(f => f.path)
  return { prefix, groups, noise, order }
}

/** Cuts from the left so the end of a path (the part that differs) stays. */
export const fit = (text: string, room: number) =>
  text.length <= room ? text : room <= 1 ? '…' : `…${text.slice(text.length - room + 1)}`

export const statText = (f: DiffFile) =>
  f.isBinary && f.added === 0 && f.removed === 0 ? 'bin' : `+${f.added} -${f.removed}`

/** Moves `d` steps through `order` from `current`, wrapping; '' when empty. */
export const step = (order: readonly string[], current: string, d: number) => {
  if (order.length === 0) return ''
  const at = order.indexOf(current)
  const from = at === -1 ? (d > 0 ? -1 : 0) : at
  return order[(((from + d) % order.length) + order.length) % order.length] ?? ''
}

export type BarCells = { add: number; del: number; empty: number }

/**
 * GitHub-style mini bar: how many of `cells` fill grows with the log of the
 * lines touched (1 line ≈ 1 cell, 1000+ fills all five), split add/remove.
 */
export const sizeBar = (added: number, removed: number, cells = 5): BarCells => {
  const total = added + removed
  if (total === 0) return { add: 0, del: 0, empty: cells }
  const filled = Math.min(cells, Math.max(1, Math.ceil(Math.log10(total + 1) * 1.6)))
  const add = Math.round((filled * added) / total)
  return { add, del: filled - add, empty: cells - filled }
}

/** The add/remove ratio over all `cells`; each side keeps a cell when non-zero. */
export const ratioBar = (added: number, removed: number, cells: number): BarCells => {
  const total = added + removed
  if (total === 0) return { add: 0, del: 0, empty: cells }
  let add = Math.round((cells * added) / total)
  if (added > 0 && add === 0) add = 1
  if (removed > 0 && add === cells) add = cells - 1
  return { add, del: cells - add, empty: 0 }
}

/** The new-side line of the first change in `hunks`: where the IDE should land. */
export const firstChangedLine = (hunks: string) => {
  const [header = '', ...lines] = hunks.split('\n')
  const start = Number(/^@@ -\d+(?:,\d+)? \+(\d+)/.exec(header)?.[1] ?? 1)
  const context = lines.findIndex(l => l.startsWith('+') || l.startsWith('-'))
  return Math.max(1, start + Math.max(0, context))
}
