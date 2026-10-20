// node compare.mjs <work/KEY/perf> [--summary before|after]
//   default    → markdown: before vs after, with deltas (Ukrainian labels; the human reads it at the Verify gate)
//   --summary  → markdown of ONE label (what perf.sh writes as <label>.md)
import fs from 'fs';
import path from 'path';

const [DIR, flag, LABEL] = process.argv.slice(2);
const load = (l, m) => { try { return JSON.parse(fs.readFileSync(path.join(DIR, l, `${m}.json`), 'utf8')); } catch { return null; } };
const meta = l => load(l, 'meta') || {};
const d = (a, b, unit = '') => {
  if (a == null || b == null) return '—';
  const diff = +(b - a).toFixed(1), pct = a ? Math.round((diff / a) * 100) : 0;
  return `${diff > 0 ? '+' : ''}${diff}${unit}${a ? ` (${pct > 0 ? '+' : ''}${pct}%)` : ''}`;
};
const L = [];
// a row is comparable only when both runs measured the same page: a role bounced to /auth/* (dead saved login)
// or a different landing path makes the delta a comparison of two different pages
const lost = x => x.loginLost ?? (x.role !== 'guest' && (x.finalPath || '').startsWith('/auth/'));
const pageOf = x => (x.finalPath || '').split('?')[0];
const invalid = (r, a) => (lost(r) || lost(a) || pageOf(r) !== pageOf(a))
  ? `🔴 різні сторінки: до → ${r.finalPath}, після → ${a.finalPath} — порівняння недійсне` : null;
let bad = 0;

if (flag === '--summary') {
  const m = meta(LABEL);
  L.push(`# ${m.key} — заміри «${LABEL}»`, '', `\`${(m.head || '').slice(0, 9)}\` · ${m.at} · ${m.base} · незакомічених src: ${m.dirty_src}`, '');
  const b = load(LABEL, 'bundle');
  if (b) L.push('## Бандл (production)', '', `initial ${b.initialRawKB} KB (gzip ${b.initialGzipKB}) · lazy ${b.lazyRawKB} KB у ${b.lazyFiles} файлах · CSS ${b.cssRawKB} KB`, '',
    '| найбільші initial | KB | gzip |', '|---|---|---|', ...b.topInitial.map(f => `| ${f.file} | ${f.rawKB} | ${f.gzipKB} |`), '');
  const v = load(LABEL, 'vitals');
  if (v) L.push('## Mobile (Pixel 7, CPU ×4, медіана)', '', '| роль · маршрут | FCP ms | LCP ms | TBT ms | long tasks | 3p JS KB | 3p KB |', '|---|---|---|---|---|---|---|',
    ...v.map(r => `| ${r.role} ${r.path}${lost(r) ? ` 🔴 → ${r.finalPath}` : ''} | ${r.median.fcpMs ?? '—'} | ${r.median.lcpMs} | ${r.median.tbtMs} | ${r.median.longTasks} | ${r.median.thirdPartyJsKB} | ${r.median.thirdPartyKB} |`), '');
  const n = load(LABEL, 'net');
  if (n) for (const r of n) {
    L.push(`## Сторонні запити — ${r.role} ${r.path} (→ ${r.finalPath}): ${r.total.req} · ${r.total.kb} KB`, '', '| host | req | KB | перший, с |', '|---|---|---|---|',
      ...Object.entries(r.hosts).sort((a, b) => b[1].kb - a[1].kb).map(([h, x]) => `| ${h} | ${x.req} | ${x.kb} | ${x.firstS} |`));
    if (r.errors.length) L.push('', `console errors: ${r.errors.map(e => '`' + e.replace(/`/g, "'") + '`').join(' · ')}`);
    L.push('');
  }
  L.push('▲ vitals/net — dev serve, не prod: дивитись на різницю до/після, не на абсолютні числа.');
  console.log(L.join('\n')); process.exit(0);
}

const mb = meta('before'), ma = meta('after');
L.push(`# ${mb.key} — до / після`, '', `до \`${(mb.head || '').slice(0, 9)}\` (${mb.at}) → після \`${(ma.head || '').slice(0, 9)}\` (${ma.at})`, '');
const bb = load('before', 'bundle'), ba = load('after', 'bundle');
if (bb && ba) L.push('## Бандл', '', '| метрика | до | після | різниця |', '|---|---|---|---|',
  ...[['initial KB', 'initialRawKB'], ['initial gzip KB', 'initialGzipKB'], ['lazy KB', 'lazyRawKB'], ['lazy файлів', 'lazyFiles'], ['CSS KB', 'cssRawKB']]
    .map(([n, k]) => `| ${n} | ${bb[k]} | ${ba[k]} | ${d(bb[k], ba[k])} |`), '');
if (bb?.lazyChunks && ba?.lazyChunks) {
  // A lazy chunk is matched by its Names (the hash changes); an unnamed chunk ('-') cannot be matched and is left out.
  const byName = cs => new Map(cs.filter(c => c.names !== '-').map(c => [c.names, c]));
  const cb = byName(bb.lazyChunks), ca = byName(ba.lazyChunks);
  const names = [...new Set([...cb.keys(), ...ca.keys()])]
    .filter(n => (cb.get(n)?.rawKB ?? 0) !== (ca.get(n)?.rawKB ?? 0)).sort();
  if (names.length) L.push('## Ліниві чанки, що змінились (за Names)', '', '| чанк | до KB (gzip) | після KB (gzip) | різниця KB |', '|---|---|---|---|',
    ...names.map(n => { const x = cb.get(n), y = ca.get(n);
      return `| ${n} | ${x ? `${x.rawKB} (${x.gzipKB})` : '—'} | ${y ? `${y.rawKB} (${y.gzipKB})` : '—'} | ${d(x?.rawKB ?? 0, y?.rawKB ?? 0)} |`; }), '');
}
if (bb?.track || ba?.track) {
  // PERF_TRACK: where each tracked module sits and how many KB of it, before vs after — «no chunk» is an answer too.
  const pats = (bb?.track || ba?.track).split('|');
  const where = (b, p) => (b?.tracked || []).filter(t => t.kbByTrack[p] != null)
    .map(t => `${t.names === '-' ? t.file : t.names} ${t.kbByTrack[p]} KB`).join(', ') || 'нема в бандлі';
  L.push('## Відстежувані модулі (PERF_TRACK, KB модуля в чанку)', '', '| модуль | до | після |', '|---|---|---|',
    ...pats.map(p => `| \`${p}\` | ${bb?.track ? where(bb, p) : '— (без PERF_TRACK)'} | ${ba?.track ? where(ba, p) : '— (без PERF_TRACK)'} |`), '');
}
const vb = load('before', 'vitals'), va = load('after', 'vitals');
if (vb && va) {
  L.push('## Mobile (медіана)', '', '| роль · маршрут | FCP ms | LCP ms | TBT ms | 3p JS KB | 3p KB |', '|---|---|---|---|---|---|');
  for (const r of vb) {
    const a = va.find(x => x.role === r.role && x.path === r.path); if (!a) continue;
    const why = invalid(r, a); if (why) { bad++; L.push(`| ${r.role} ${r.path} | ${why} | | | | |`); continue; }
    const c = k => `${r.median[k]} → ${a.median[k]} (${d(r.median[k], a.median[k])})`;
    L.push(`| ${r.role} ${r.path} | ${c('fcpMs')} | ${c('lcpMs')} | ${c('tbtMs')} | ${c('thirdPartyJsKB')} | ${c('thirdPartyKB')} |`);
  }
  L.push('');
}
const nb = load('before', 'net'), na = load('after', 'net');
if (nb && na) {
  L.push('## Сторонні запити', '', '| роль · маршрут | запитів | KB | зникли хости | нові хости | console errors |', '|---|---|---|---|---|---|');
  for (const r of nb) {
    const a = na.find(x => x.role === r.role && x.path === r.path); if (!a) continue;
    const why = invalid(r, a); if (why) { bad++; L.push(`| ${r.role} ${r.path} | ${why} | | | | |`); continue; }
    const gone = Object.keys(r.hosts).filter(h => !a.hosts[h]), added = Object.keys(a.hosts).filter(h => !r.hosts[h]);
    L.push(`| ${r.role} ${r.path} | ${r.total.req} → ${a.total.req} | ${r.total.kb} → ${a.total.kb} (${d(r.total.kb, a.total.kb)}) | ${gone.join(', ') || '—'} | ${added.join(', ') || '—'} | ${r.errors.length} → ${a.errors.length} |`);
  }
  L.push('');
}
if (bad) L.push(`🔴 ${bad} рядк(и) недійсні: маршрут відкрив іншу сторінку (здебільшого — мертвий збережений логін ролі). Перезбережи логін (playwright-cli → state-save) і повтори той замір; ці рядки — не доказ.`, '');
L.push('▲ vitals/net — dev serve, не prod: доказ — різниця на однаковому стенді. TBT/LCP коливаються ±10–15% між прогонами; менша різниця — шум.');
console.log(L.join('\n'));
