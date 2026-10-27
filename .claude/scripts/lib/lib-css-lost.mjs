// lib-css-lost.mjs <worktree> <merge-base> — the Material CSS an <app-icon> lost by replacing a <mat-icon>.
// WHY (L-060, ISTL-7708): Material styles `.mat-icon` through context — `.mat-mdc-form-field-icon-prefix > .mat-icon
// { padding: 0 12px }`, the 18px chip-remove icon, `label .mat-icon { 1em }`. A custom element drops all of it and
// no spec or verify row without a "before" number sees it: two fix rounds. Found mechanically here, before verify.
// For each src/**/*.html in the diff that removed a `<mat-icon` or added an `<app-icon` (any glyph it replaced
// — `<i class="fa…">` too — sat in the same Material context), the NEW template is parsed with the worktree's
// own @angular/compiler; each <app-icon> in a known context (form-field prefix/suffix, chip, label, a mat-*-button's matButtonIcon slot)
// is matched against the rule text grepped from the worktree's @angular/material/fesm2022/*.mjs each run (no rule
// found → silent). A hit already compensated is settled, not printed (L-079 — 13 compensated hits repeated on
// every Check taught everyone to skip the line): size → the icon's `size`/`[size]`; padding/margin → a rule in the
// component's own .scss, on one of the icon's classes or on `<context> app-icon`, with padding/margin AND a
// non-inline `display` (an inline host spreads them over empty fragments), or a horizontal margin.
// Settled count → stderr `lib-css-settled <n>`.
// Prints `lib-css<TAB><file:line><TAB><app-icon …> lost «<selector> { <decls> }»`. Called by ship-preflight.sh § scan.
import { execFileSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

const [wt, mb] = process.argv.slice(2)
if (!wt || !mb) { console.error('usage: lib-css-lost.mjs <worktree> <merge-base>'); process.exit(2) }

// files whose diff removed a <mat-icon or added an <app-icon
const diff = (() => { try {
  return execFileSync('git', ['-C', wt, 'diff', '-U0', '--no-color', '--no-ext-diff', mb, '--', 'src/**/*.html'],
    { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] })
} catch { return '' } })()
const files = new Set()
let cur = null
for (const l of diff.split('\n')) {
  if (l.startsWith('+++ ')) cur = l.startsWith('+++ b/') ? l.slice(6) : null
  else if (cur && l.startsWith('-') && !l.startsWith('---') && l.includes('<mat-icon')) files.add(cur)
  else if (cur && l.startsWith('+') && !l.startsWith('+++') && l.includes('<app-icon')) files.add(cur)
}
if (!files.size) process.exit(0)

let parseTemplate
try {
  const req = createRequire(join(wt, 'package.json'))
  ;({ parseTemplate } = await import(pathToFileURL(req.resolve('@angular/compiler')).href))
} catch { process.exit(0) }   // no node_modules in the worktree → nothing to compare against

// Material's CSS ships as JS string literals: unescape, split into `selectors { decls }` rules
const matDir = join(wt, 'node_modules/@angular/material/fesm2022')
const rules = []
if (existsSync(matDir)) for (const f of readdirSync(matDir).filter((f) => f.endsWith('.mjs'))) {
  const css = readFileSync(join(matDir, f), 'utf8').replace(/\\n/g, '\n')
  for (const m of css.matchAll(/([^{}"'`;]+)\{([^{}]*)\}/g))
    rules.push({ sels: m[1].split(',').map((s) => s.replace(/\s+/g, ' ').trim()), decls: m[2] })
}
const ruleFor = (sel) => {
  const r = rules.find((r) => r.sels.includes(sel))
  return r && r.decls.split(';').map((d) => d.replace(/\s+/g, ' ').trim()).filter(Boolean).join('; ')
}

const PREFIX = /^(matprefix|maticonprefix)$/, SUFFIX = /^(matsuffix|maticonsuffix)$/
const CHIP = /^(matchipremove|matchipedit|matchiptrailingicon)$/
const attrs = (n) => [...(n.attributes || []), ...(n.inputs || []), ...(n.outputs || [])].map((a) => String(a.name).toLowerCase())
const BUTTONS = [['mat-button', '.mat-mdc-button'], ['mat-stroked-button', '.mat-mdc-outlined-button'],
  ['mat-flat-button', '.mat-mdc-unelevated-button'], ['mat-raised-button', '.mat-mdc-raised-button']]
const SIZE = new Set(['width', 'height', 'font-size']), BOX = new Set(['padding', 'margin'])
const INLINE_FREE = /^(block|inline-block|flex|inline-flex|grid|inline-grid)$/

// the component's own .scss, flattened: [{ sel, props: Map }] — `&` and nesting resolved, comments dropped
const scssRules = (file) => {
  const p = join(wt, file.replace(/\.html$/, '.scss'))
  if (!existsSync(p)) return []
  const s = readFileSync(p, 'utf8').replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\n]*/g, '')
  const out = [], stack = [{ sels: [''], props: new Map() }]
  let buf = ''
  for (const ch of s) {
    if (ch === '{') {
      const parents = stack[stack.length - 1].sels
      const own = buf.split(',').map((x) => x.replace(/\s+/g, ' ').trim()).filter(Boolean)
      const sels = parents.flatMap((pa) => own.map((o) => o.includes('&') ? o.replace(/&/g, pa) : `${pa} ${o}`.trim()))
      const node = { sels, props: new Map() }
      stack.push(node); out.push(node); buf = ''
    } else if (ch === ';' || ch === '}') {
      const m = buf.match(/^\s*([a-z-]+)\s*:\s*([^;]+?)\s*$/)
      if (m) stack[stack.length - 1].props.set(m[1], m[2])
      buf = ''
      if (ch === '}' && stack.length > 1) stack.pop()
    } else buf += ch
  }
  return out.flatMap((r) => r.sels.map((sel) => ({ sel, props: r.props })))
}
const isEl = (n) => n && typeof n.name === 'string' && Array.isArray(n.children) && !('tagName' in n)
const KIDS = ['children', 'branches', 'cases', 'empty', 'placeholder', 'loading', 'error']

let settled = 0
for (const file of files) {
  const scss = scssRules(file)
  const abs = join(wt, file)
  if (!existsSync(abs)) continue
  const src = readFileSync(abs, 'utf8')
  let nodes
  try { ({ nodes } = parseTemplate(src, file, { preserveWhitespaces: false })) } catch { continue }
  const walk = (list, anc) => {
    for (const n of list || []) {
      if (!n || typeof n !== 'object') continue
      if (isEl(n) && n.name === 'app-icon') {
        const own = attrs(n), parent = anc[anc.length - 1]
        const ctx = []
        if (own.some((a) => PREFIX.test(a))) ctx.push('.mat-mdc-form-field-icon-prefix > .mat-icon')
        if (own.some((a) => SUFFIX.test(a))) ctx.push('.mat-mdc-form-field-icon-suffix > .mat-icon')
        if (own.some((a) => CHIP.test(a)) || (parent && attrs(parent).some((a) => CHIP.test(a))))
          ctx.push('.mat-mdc-chip-remove .mat-icon')
        if (anc.some((a) => a.name === 'mat-label')) ctx.push('.mat-mdc-form-field label .mat-icon')
        // only the icon slot: Material spaces `.mat-icon` beside the label; a bare glyph in the label never had it
        const btn = own.includes('matbuttonicon') && parent && BUTTONS.find(([a]) => attrs(parent).includes(a))
        if (btn) ctx.push(`${btn[1]} > .mat-icon`)
        const sized = own.includes('size')
        const classes = (n.attributes || []).filter((a) => a.name === 'class').flatMap((a) => String(a.value).split(/\s+/)).filter(Boolean)
        // spacing is held by the icon's own rule: padding/margin with a non-inline display, or a horizontal margin
        // (an inline box keeps those) — on one of its classes or on `<context> app-icon`
        const spaced = scss.some((r) => [...r.props.keys()].some((k) => /^(padding|margin)/.test(k)
            && (INLINE_FREE.test(r.props.get('display') || '') || /^margin-(left|right|inline)/.test(k)))
          && (classes.some((c) => new RegExp(`\\.${c}(?![\\w-])`).test(r.sel))
            || /app-icon\b/.test(r.sel) && ctx.some((s) => r.sel.includes(s.split(' ')[0]))))
        const sp = n.startSourceSpan || n.sourceSpan
        const tag = src.slice(sp.start.offset, sp.end.offset).replace(/\s+/g, ' ').slice(0, 90)
        for (const sel of ctx) {
          const d = ruleFor(sel)
          if (!d) continue
          const props = d.split('; ').map((x) => x.split(':')[0].trim()).filter((x) => x !== 'box-sizing')
          const ok = props.every((pr) => (SIZE.has(pr) && sized) || (BOX.has(pr.replace(/-(top|right|bottom|left)$/, '')) && spaced))
          if (ok) { settled++; continue }
          console.log(`lib-css\t${file}:${sp.start.line + 1}\t${tag} lost «${sel} { ${d} }»`)
        }
      }
      const next = isEl(n) ? [...anc, n] : anc
      for (const k of KIDS) {
        const v = n[k]
        if (Array.isArray(v)) walk(v, next)
        else if (v && typeof v === 'object' && Array.isArray(v.children)) walk([v], next)
      }
    }
  }
  walk(nodes, [])
}
if (settled) console.error(`lib-css-settled ${settled}`)
