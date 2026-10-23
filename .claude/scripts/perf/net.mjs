// node net.mjs <base> <routes.json> <state-dir>  → JSON per route: 3rd-party requests by host + console errors.
// Desktop 1920×1080, fresh context, 12 s window from the document request. Navigates only, never clicks.
import fs from 'fs';
import { createRequire } from 'module';
const ROOT = new URL('../../../e2e-tests/package.json', import.meta.url).pathname; // Playwright from the company e2e repo's checkout
const { chromium } = createRequire(ROOT)('playwright');

const [BASE, ROUTES, STATES] = process.argv.slice(2);
const routes = JSON.parse(fs.readFileSync(ROUTES, 'utf8'));
const host = new URL(BASE).host;
const browser = await chromium.launch({ channel: 'chrome' });
const out = [];
for (const { role, path } of routes) {
  const ctx = await browser.newContext({ viewport: { width: 1920, height: 1080 }, serviceWorkers: 'block',
    ...(role !== 'guest' ? { storageState: `${STATES}/${role}.json` } : {}) });
  const page = await ctx.newPage();
  const cdp = await ctx.newCDPSession(page);
  await cdp.send('Network.enable');
  const reqs = new Map(); let t0 = null; const errors = new Set();
  cdp.on('Network.requestWillBeSent', e => {
    if (t0 === null && e.type === 'Document') t0 = e.timestamp;
    reqs.set(e.requestId, { url: e.request.url, t: e.timestamp, bytes: 0 });
  });
  cdp.on('Network.loadingFinished', e => { const r = reqs.get(e.requestId); if (r) r.bytes = e.encodedDataLength; });
  page.on('console', m => { if (m.type() === 'error') errors.add(m.text().slice(0, 160)); });
  page.on('pageerror', e => errors.add('pageerror: ' + String(e.message).slice(0, 160)));
  await page.goto(BASE + path, { waitUntil: 'load' }).catch(e => errors.add('goto: ' + e.message.slice(0, 120)));
  await page.waitForTimeout(12000);
  const hosts = {};
  for (const r of reqs.values()) {
    if (!/^https?:/.test(r.url)) continue;
    const h = new URL(r.url).host;
    if (h === host || /localhost|127\.0\.0\.1/.test(h)) continue;
    const x = (hosts[h] ??= { req: 0, kb: 0, firstS: null });
    x.req++; x.kb += r.bytes / 1024;
    const s = t0 === null ? null : +(r.t - t0).toFixed(1);
    if (s !== null && (x.firstS === null || s < x.firstS)) x.firstS = s;
  }
  for (const x of Object.values(hosts)) x.kb = +x.kb.toFixed(1);
  const total = Object.values(hosts).reduce((a, x) => ({ req: a.req + x.req, kb: +(a.kb + x.kb).toFixed(1) }), { req: 0, kb: 0 });
  const finalPath = page.url().replace(BASE, '');
  out.push({ role, path, finalPath, loginLost: role !== 'guest' && finalPath.startsWith('/auth/'), total, hosts, errors: [...errors].slice(0, 10) });
  console.error(`  ${role} ${path}: ${total.req} 3p req · ${total.kb} KB · ${errors.size} console error(s)`);
  await ctx.close();
}
await browser.close();
console.log(JSON.stringify(out, null, 1));
