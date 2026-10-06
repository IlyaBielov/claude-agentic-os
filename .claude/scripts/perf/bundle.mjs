// node bundle.mjs <build-output-dir> <build.log>  → JSON: initial / lazy totals (raw + gzip) and the 10 largest initial files.
// "Initial" = the files Angular lists before "Lazy chunk files" in build.log (its own initial-budget set).
import fs from 'fs';
import path from 'path';
import zlib from 'zlib';

const [dir, logPath] = process.argv.slice(2);
const log = fs.readFileSync(logPath, 'utf8');
const initial = new Set([...log.split('Lazy chunk files')[0].matchAll(/^(\S+\.(?:js|css))\s*\|/gm)].map(m => m[1]));
const browser = fs.existsSync(path.join(dir, 'browser')) ? path.join(dir, 'browser') : dir;
const kb = n => +(n / 1024).toFixed(1);
const t = { initialRaw: 0, initialGzip: 0, lazyRaw: 0, lazyGzip: 0, lazyFiles: 0, cssRaw: 0 };
const files = [];
for (const f of fs.readdirSync(browser)) {
  if (!/\.(js|css)$/.test(f)) continue;
  const b = fs.readFileSync(path.join(browser, f));
  const g = zlib.gzipSync(b).length;
  if (f.endsWith('.css')) t.cssRaw += b.length;
  if (initial.has(f)) { t.initialRaw += b.length; t.initialGzip += g; files.push({ file: f, rawKB: kb(b.length), gzipKB: kb(g) }); }
  else { t.lazyRaw += b.length; t.lazyGzip += g; t.lazyFiles++; }
}
files.sort((a, b) => b.rawKB - a.rawKB);
console.log(JSON.stringify({
  initialFiles: initial.size, initialRawKB: kb(t.initialRaw), initialGzipKB: kb(t.initialGzip),
  lazyFiles: t.lazyFiles, lazyRawKB: kb(t.lazyRaw), lazyGzipKB: kb(t.lazyGzip), cssRawKB: kb(t.cssRaw),
  topInitial: files.slice(0, 10),
}, null, 1));
