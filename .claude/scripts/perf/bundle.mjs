// node bundle.mjs <build-output-dir> <build.log>  → JSON: initial / lazy totals (raw + gzip), the 10 largest initial files
// and every lazy chunk by its build.log Names (hashed file names change between builds; Names do not).
// PERF_TRACK=<regex> adds `tracked`: for every output file, the stats.json input bytes matching each alternative
// of the regex (`a|b|c` → a, b, c) — which chunk a module lives in, and how much of it, before vs after.
// "Initial" = the files Angular lists before "Lazy chunk files" in build.log (its own initial-budget set).
import fs from 'fs';
import path from 'path';
import zlib from 'zlib';

const [dir, logPath] = process.argv.slice(2);
const log = fs.readFileSync(logPath, 'utf8');
const initial = new Set([...log.split('Lazy chunk files')[0].matchAll(/^(\S+\.(?:js|css))\s*\|/gm)].map(m => m[1]));
const browser = fs.existsSync(path.join(dir, 'browser')) ? path.join(dir, 'browser') : dir;
const kb = n => +(n / 1024).toFixed(1);
const lazyNames = new Map([...(log.split('Lazy chunk files')[1] || '').matchAll(/^(\S+\.js)\s*\|\s*([^|]*?)\s*\|/gm)].map(m => [m[1], m[2] || '-']));
const lazyChunks = [];
const t = { initialRaw: 0, initialGzip: 0, lazyRaw: 0, lazyGzip: 0, lazyFiles: 0, cssRaw: 0 };
const files = [];
for (const f of fs.readdirSync(browser)) {
  if (!/\.(js|css)$/.test(f)) continue;
  const b = fs.readFileSync(path.join(browser, f));
  const g = zlib.gzipSync(b).length;
  if (f.endsWith('.css')) t.cssRaw += b.length;
  if (initial.has(f)) { t.initialRaw += b.length; t.initialGzip += g; files.push({ file: f, rawKB: kb(b.length), gzipKB: kb(g) }); }
  else {
    t.lazyRaw += b.length; t.lazyGzip += g; t.lazyFiles++;
    if (lazyNames.has(f)) lazyChunks.push({ file: f, names: lazyNames.get(f), rawKB: kb(b.length), gzipKB: kb(g) });
  }
}
files.sort((a, b) => b.rawKB - a.rawKB);
const tracked = [];
const statsPath = path.join(dir, 'stats.json');
if (process.env.PERF_TRACK && fs.existsSync(statsPath)) {
  const pats = process.env.PERF_TRACK.split('|').map(p => [p, new RegExp(p)]);
  for (const [out, o] of Object.entries(JSON.parse(fs.readFileSync(statsPath, 'utf8')).outputs || {})) {
    const f = path.basename(out);
    if (!/\.js$/.test(f)) continue;
    const hit = {};
    for (const [inp, x] of Object.entries(o.inputs || {}))
      for (const [p, re] of pats) if (re.test(inp)) hit[p] = (hit[p] || 0) + (x.bytesInOutput || 0);
    if (Object.keys(hit).length) tracked.push({ file: f, names: lazyNames.get(f) || (initial.has(f) ? 'initial' : '-'),
      rawKB: kb(fs.statSync(path.join(browser, f)).size), kbByTrack: Object.fromEntries(Object.entries(hit).map(([p, b]) => [p, kb(b)])) });
  }
}
console.log(JSON.stringify({
  initialFiles: initial.size, initialRawKB: kb(t.initialRaw), initialGzipKB: kb(t.initialGzip),
  lazyFiles: t.lazyFiles, lazyRawKB: kb(t.lazyRaw), lazyGzipKB: kb(t.lazyGzip), cssRawKB: kb(t.cssRaw),
  topInitial: files.slice(0, 10),
  lazyChunks: lazyChunks.sort((a, b) => b.rawKB - a.rawKB),
  ...(process.env.PERF_TRACK ? { track: process.env.PERF_TRACK, tracked } : {}),
}, null, 1));
