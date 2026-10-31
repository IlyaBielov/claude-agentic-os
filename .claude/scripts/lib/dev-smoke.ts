// dev-smoke.ts — the `## dev-smoke` section of a merged ticket (os-rebuild step 6): which rows the dev smoke drives,
// and the section's rows recorded and counted. Called by lib/dev-smoke.sh (merge-to-dev.sh --smoke · --smoke-record ·
// --smoke-close); never by an agent directly.
//
// WHY: the merged tree is verified before the push (merge-to-dev.sh), but what QA opens is the DEPLOYED dev build —
// a stale service worker, a missing asset, a host the CSP / Cloudflare blocks, a dev-only flag. Only the ticket's ★
// rows go to dev (rules/flow-verify-design.md: one headline per criterion), never the whole round: the smoke is
// bounded (10 min) and dev is shared and unstable — environment trouble is 🟤 SKIPPED, never FAILED.
//
//   stars  <scenarios.md>              TSV per row to drive: `star\t<ac>\t<route>\t<name>` — a runtime ★ (route e2e /
//                                      manual; unit and check headlines cannot run on a deployed build) · `ui\t<ac>` —
//                                      a criterion whose check rows name design-check (design-check --url on dev)
//   record <section-file>  (stdin)     `- [x] <title> — PASS|FAILED|SKIPPED…` + indented sub-lines: each replaces the
//                                      `- [ ] <title> — ⏳` row of the LAST `## dev-smoke` section in place; a title
//                                      not there, no verdict word → REFUSED, nothing written
//   close  <section-file>              `### Verdict: PASS|FAILED|PARTIAL|SKIPPED · <ISO>` under the last section; prints
//                                      `FAILED\t<ac|own>\t<title>\t<note>` per FAILED row, then `RESULT: <verdict>`
// Exit 0 · 2 refused.
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { specMap } from './criteria.ts'

const [mode, file] = process.argv.slice(2)
const fail = (msg: string): never => { console.log(`REFUSED: ${msg}`); process.exit(2) }
if (mode === undefined || file === undefined) fail('usage: dev-smoke.ts stars <scenarios.md> | record <file> | close <file>')
if (!existsSync(file)) fail(`no such file: ${file}`)
const text = readFileSync(file, 'utf8')

if (mode === 'stars') {
  const map = specMap(text)
  const seen = new Set<string>()
  for (const r of map) {
    if (!r.headline || !['e2e', 'manual'].includes(r.route)) continue
    if (seen.has(r.name)) continue
    seen.add(r.name)
    console.log(['star', String(r.parents[0] ?? 'own'), r.route, r.name].join('\t'))
  }
  const ui = [...new Set(map.filter(r => r.route === 'check' && /design-check/.test(r.targetCell)).flatMap(r => r.parents))].sort((a, b) => a - b)
  for (const n of ui) console.log(`ui\t${n}`)
  process.exit(0)
}

// the last `## dev-smoke` section: [start, end) line indexes
const lines = text.split('\n')
const start = lines.reduce((at, l, i) => (l.startsWith('## dev-smoke') ? i : at), -1)
if (start === -1) fail(`no ## dev-smoke section in ${file}`)
let end = lines.findIndex((l, i) => i > start && /^## /.test(l))
if (end === -1) end = lines.length
const WORD = /^(PASS|FAILED|SKIPPED|🟤)/
const titleOf = (l: string) => /^- \[[ x]\] (.+?) — /.exec(l)?.[1]

if (mode === 'record') {
  const input = readFileSync(0, 'utf8').split('\n')
  const blocks: { title: string; lines: string[] }[] = []
  for (const l of input) {
    if (/^- \[x\] /.test(l)) {
      const m = /^- \[x\] (.+?) — (.*)$/.exec(l)
      if (m === null || !WORD.test(m[2] ?? '')) { fail(`no verdict word (PASS · FAILED · SKIPPED) in: ${l.slice(0, 120)}`); continue }
      blocks.push({ title: m[1] ?? '', lines: [l] })
    } else if (/^\s+\S/.test(l) && blocks.length > 0) blocks[blocks.length - 1]?.lines.push(l)
    else if (l.trim() !== '') fail(`not a row or a sub-line: ${l.slice(0, 120)}`)
  }
  if (blocks.length === 0) fail('nothing to record (stdin: `- [x] <title> — PASS: …`)')
  const sec = lines.slice(start, end)
  for (const b of blocks) {
    const i = sec.findIndex(l => l.startsWith('- [ ] ') && titleOf(l) === b.title)
    if (i === -1) fail(`not an open row of the last ## dev-smoke section (copy the title verbatim): ${b.title}`)
    let j = i + 1
    while (j < sec.length && /^\s+\S/.test(sec[j] ?? '')) j++
    sec.splice(i, j - i, ...b.lines)
  }
  writeFileSync(file, [...lines.slice(0, start), ...sec, ...lines.slice(end)].join('\n'))
  console.log(`RECORDED: ${blocks.length} dev-smoke row(s)`)
  process.exit(0)
}

if (mode === 'close') {
  const sec = lines.slice(start, end)
  const rows = sec.filter(l => /^- \[[ x]\] /.test(l))
  const done = rows.filter(l => l.startsWith('- [x] '))
  const verdictOf = (l: string) => (/ — (PASS|FAILED|SKIPPED|🟤)/.exec(l)?.[1] ?? '').replace('🟤', 'SKIPPED')
  const failed = done.filter(l => verdictOf(l) === 'FAILED')
  const open = rows.length - done.length
  const stars = done.filter(l => / ★ AC|^- \[x\] ★ /.test(l))
  const verdict = failed.length > 0 ? 'FAILED' : open > 0 ? 'PARTIAL'
    : rows.length === 0 || (stars.length > 0 ? stars.every(l => verdictOf(l) === 'SKIPPED') : done.every(l => verdictOf(l) === 'SKIPPED')) ? 'SKIPPED' : 'PASS'
  for (const l of failed) {
    const title = titleOf(l) ?? ''
    const ac = /\bAC(\d+)\b/.exec(title)?.[1]
    console.log(['FAILED', ac === undefined ? 'own' : `AC${ac}`, title, l.replace(/^.*? — FAILED:?\s*/, '')].join('\t'))
  }
  const kept = sec.filter(l => !/^### Verdict: /.test(l))
  while (kept.length > 0 && kept[kept.length - 1] === '') kept.pop()
  kept.push(`### Verdict: ${verdict} · ${new Date().toISOString().replace(/\.\d+Z$/, 'Z')}`, '')
  writeFileSync(file, [...lines.slice(0, start), ...kept, ...lines.slice(end)].join('\n'))
  console.log(`RESULT: ${verdict}`)
  process.exit(0)
}
fail(`unknown mode '${mode}' (stars · record · close)`)
