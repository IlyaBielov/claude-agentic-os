// lib-css-lost.mjs <worktree> <merge-base> — the Material CSS an <app-icon> lost by replacing a <mat-icon>.
// WHY (L-060, ISTL-7708): Material styles `.mat-icon` through context — `.mat-mdc-form-field-icon-prefix > .mat-icon
// { padding: 0 12px }`, the 18px chip-remove icon, `label .mat-icon { 1em }`. A custom element drops all of it and
// no spec or verify row without a "before" number sees it: two fix rounds. Found mechanically here, before verify.
// For each src/**/*.html in the diff where `<mat-icon` was removed, the NEW template is parsed with the worktree's
// own @angular/compiler; each <app-icon> in a known context is matched against the rule text grepped from the
// worktree's @angular/material/fesm2022/*.mjs each run (no rule found → silent).
// Prints `lib-css<TAB><file:line><TAB><app-icon …> lost «<selector> { <decls> }»`. Called by ship-preflight.sh § scan.
import { execFileSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

const [wt, mb] = process.argv.slice(2)
if (!wt || !mb) { console.error('usage: lib-css-lost.mjs <worktree> <merge-base>'); process.exit(2) }

// files whose diff removed a <mat-icon
const diff = (() => { try {
  return execFileSync('git', ['-C', wt, 'diff', '-U0', '--no-color', '--no-ext-diff', mb, '--', 'src/**/*.html'],
    { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] })
} catch { return '' } })()
const files = new Set()
let cur = null
for (const l of diff.split('\n')) {
  if (l.startsWith('--- ')) cur = l.startsWith('--- a/') ? l.slice(6) : null
  else if (cur && l.startsWith('-') && !l.startsWith('---') && l.includes('<mat-icon')) files.add(cur)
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
const isEl = (n) => n && typeof n.name === 'string' && Array.isArray(n.children) && !('tagName' in n)
const KIDS = ['children', 'branches', 'cases', 'empty', 'placeholder', 'loading', 'error']

for (const file of files) {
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
        const sp = n.startSourceSpan || n.sourceSpan
        const tag = src.slice(sp.start.offset, sp.end.offset).replace(/\s+/g, ' ').slice(0, 90)
        for (const sel of ctx) {
          const d = ruleFor(sel)
          if (d) console.log(`lib-css\t${file}:${sp.start.line + 1}\t${tag} lost «${sel} { ${d} }»`)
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
