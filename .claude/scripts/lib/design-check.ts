// lib/design-check.ts — the pure half of scripts/check/design-check.sh (os-rebuild 4.6): parse the design checklist,
// build the in-page measuring function, compare what the browser measured with what the design says.
// No browser, no network, no filesystem writes — the shell drives playwright-cli and feeds the results back here,
// so the selftest runs it on fixtures (tests/design-check-selftest.sh).
//
//   node design-check.ts rows <design.md> [<node-id>]      → JSON rows [{i, el, sel, bp, state, prop, expected, route}]
//                                                           from every `### Checklist` table (rules/flow-figma.md § Design
//                                                           checklist), or the one of <node-id>
//   node design-check.ts evalfn <rows.json> <bp> <state> [<i>]
//                                                         → the `() => …` function playwright-cli evals: the rows of that
//                                                           breakpoint × state (or row <i> alone) → JSON [{i, found, value}]
//   node design-check.ts compare <rows.json> <measured.json> <tokens.tsv>
//                                                         → one line per row `елемент · брейкпоінт · стан · очікувано · є ·
//                                                           PASS|FAIL|SKIPPED`, last line `RESULT: PASS | FAIL (n)`
// Comparison (the risk row of os-rebuild § 5 — no false FAIL from fonts): sizes ±1px; colours as hex, a token name
// (`--text-main-900`, `var(--x)`, `text/main-900`) resolved through design-tokens.sh map (<tokens.tsv>: `name\thex`);
// `text` exactly (trimmed, spaces collapsed); anything else as the computed string. States the script can drive:
// default · hover · focus; the rest (active, disabled, empty, loading, error) are SKIPPED — verify sets them up.
import { readFileSync } from 'node:fs'

type Row = { i: number; el: string; sel: string; bp: number; state: string; prop: string; expected: string; route: string }
type Measured = { i: number; found: boolean; value: string }

export const DRIVEN = ['default', 'hover', 'focus']
const SIZE = /^(width|height|min-width|min-height|max-width|max-height|top|left|right|bottom|gap|row-gap|column-gap|font-size|line-height|letter-spacing|border-radius|border-width|(padding|margin)(-(top|right|bottom|left))?|border-(top|right|bottom|left)-width)$/
const COLOR = /(^|-)color$|^(fill|stroke|background)$/

const cell = (s: string) => s.trim().replace(/^`(.*)`$/, '$1').trim()

export function rows(md: string, node?: string): Row[] {
  const out: Row[] = []
  let cur = '', route = '', inList = false
  for (const line of md.split('\n')) {
    const h2 = /^## (\S+)/.exec(line)
    if (h2) { cur = h2[1]; route = ''; inList = false; continue }
    const r = /^route:\s*(\S+)/.exec(line)
    if (r) { route = r[1]; continue }
    if (/^###\s/.test(line)) { inList = /^###\s+Checklist\b/i.test(line); continue }
    if (!inList || (node && cur !== node) || !line.trim().startsWith('|')) continue
    const c = line.trim().replace(/^\||\|$/g, '').split('|').map(cell)
    if (c.length < 6 || /^-+$/.test(c[0].replace(/:/g, '')) || /^елемент$/i.test(c[0])) continue
    const bp = parseInt(c[2], 10)
    if (!Number.isFinite(bp)) continue
    out.push({ i: out.length, el: c[0], sel: c[1], bp, state: (c[3] || 'default').toLowerCase(), prop: c[4], expected: c[5], route })
  }
  return out
}

// the function playwright-cli evaluates in the page — self-contained, the rows inlined as JSON
export function evalfn(all: Row[], bp: number, state: string, only?: number): string {
  const mine = all.filter(r => r.bp === bp && r.state === state && (only === undefined || r.i === only))
    .map(r => ({ i: r.i, sel: r.sel, prop: r.prop }))
  return `() => JSON.stringify(${JSON.stringify(mine)}.map(r => { const e = document.querySelector(r.sel); ` +
    `if (!e) return { i: r.i, found: false, value: '' }; const b = e.getBoundingClientRect(); let v; ` +
    `if (r.prop === 'width') v = b.width + 'px'; else if (r.prop === 'height') v = b.height + 'px'; ` +
    `else if (r.prop === 'text') v = (e.textContent || '').replace(/\\s+/g, ' ').trim(); ` +
    `else v = getComputedStyle(e).getPropertyValue(r.prop); return { i: r.i, found: true, value: String(v).trim() }; }))`
}

const hex2 = (n: number) => Math.round(n).toString(16).padStart(2, '0')
export function toHex(v: string): string | null {
  const s = v.trim().toLowerCase()
  let m = /^#([0-9a-f]{3,8})$/.exec(s)
  if (m) {
    let h = m[1]
    if (h.length === 3 || h.length === 4) h = [...h].map(c => c + c).join('')
    return '#' + (h.length === 8 && h.endsWith('ff') ? h.slice(0, 6) : h)
  }
  m = /^rgba?\(\s*([\d.]+)[\s,]+([\d.]+)[\s,]+([\d.]+)(?:[\s,/]+([\d.]+%?))?\s*\)$/.exec(s)
  if (m) {
    const a = m[4] === undefined ? 1 : m[4].endsWith('%') ? parseFloat(m[4]) / 100 : parseFloat(m[4])
    return '#' + hex2(+m[1]) + hex2(+m[2]) + hex2(+m[3]) + (a >= 1 ? '' : hex2(a * 255))
  }
  return null
}
const normName = (n: string) => '--' + n.trim().toLowerCase().replace(/^var\(\s*/, '').replace(/\)$/, '').replace(/^-+/, '').replace(/[/\s_]+/g, '-')

export function expectedColor(exp: string, tokens: Map<string, string>): { hex: string | null; label: string } {
  const h = toHex(exp)
  if (h) return { hex: h, label: exp }
  const n = normName(exp)
  const t = tokens.get(n)
  return t ? { hex: toHex(t), label: `${n} ${t}` } : { hex: null, label: `${exp} (no token)` }
}

export function compare(all: Row[], measured: Measured[], tokens: Map<string, string>): { lines: string[]; failed: number } {
  const byI = new Map(measured.map(m => [m.i, m]))
  const lines: string[] = []
  let failed = 0
  for (const r of all) {
    const head = `${r.el} · ${r.bp} · ${r.state}`
    if (!DRIVEN.includes(r.state)) { lines.push(`${head} · ${r.expected} · — · SKIPPED (стан «${r.state}» задає verify)`); continue }
    const m = byI.get(r.i)
    if (!m) { lines.push(`${head} · ${r.expected} · не виміряно · FAIL`); failed++; continue }
    if (!m.found) { lines.push(`${head} · ${r.expected} · немає елемента ${r.sel} · FAIL`); failed++; continue }
    let ok: boolean, exp = r.expected, got = m.value
    if (SIZE.test(r.prop)) {
      const e = parseFloat(r.expected), g = parseFloat(m.value)
      ok = Number.isFinite(e) && Number.isFinite(g) && Math.abs(e - g) <= 1
      got = Number.isFinite(g) ? `${Math.round(g * 10) / 10}px` : m.value
    } else if (COLOR.test(r.prop)) {
      const e = expectedColor(r.expected, tokens), g = toHex(m.value)
      ok = e.hex !== null && g !== null && e.hex === g
      exp = e.label; got = g || m.value
    } else if (r.prop === 'text') {
      ok = r.expected.replace(/\s+/g, ' ').trim() === m.value
    } else {
      ok = r.expected.trim().toLowerCase() === m.value.trim().toLowerCase()
    }
    if (!ok) failed++
    lines.push(`${head} · ${r.prop} ${exp} · ${got} · ${ok ? 'PASS' : 'FAIL'}`)
  }
  return { lines, failed }
}

function main(a: string[]) {
  const [cmd, ...rest] = a
  if (cmd === 'rows' && rest[0]) { console.log(JSON.stringify(rows(readFileSync(rest[0], 'utf8'), rest[1]))); return 0 }
  if (cmd === 'evalfn' && rest.length >= 3) {
    console.log(evalfn(JSON.parse(readFileSync(rest[0], 'utf8')), +rest[1], rest[2], rest[3] === undefined ? undefined : +rest[3])); return 0
  }
  if (cmd === 'compare' && rest.length === 3) {
    const tokens = new Map<string, string>()
    for (const l of readFileSync(rest[2], 'utf8').split('\n')) { const [n, h] = l.split('\t'); if (n && h) tokens.set(n.trim(), h.trim()) }
    const { lines, failed } = compare(JSON.parse(readFileSync(rest[0], 'utf8')), JSON.parse(readFileSync(rest[1], 'utf8')), tokens)
    lines.forEach(l => console.log(l))
    console.log(failed ? `RESULT: FAIL (${failed})` : 'RESULT: PASS')
    return failed ? 1 : 0
  }
  console.error('usage: design-check.ts rows <design.md> [node] | evalfn <rows.json> <bp> <state> [i] | compare <rows.json> <measured.json> <tokens.tsv>')
  return 2
}
process.exitCode = main(process.argv.slice(2))
