// node vitals.mjs <base> <routes.json> <state-dir> <runs>  → JSON per route: N runs + median.
// Mobile (Pixel 7 emulation, CPU throttled ×4), fresh context per run, 13 s settle. Navigates only.
import fs from 'fs';
import { createRequire } from 'module';
import { execFileSync } from 'child_process';
// Playwright from the playwright-cli install (the company e2e checkout that used to carry it is gone, 2026-11-01);
// PERF_PLAYWRIGHT_FROM=<a package.json that depends on playwright> overrides it
const ROOT = process.env.PERF_PLAYWRIGHT_FROM
  || `${execFileSync('npm', ['root', '-g'], { encoding: 'utf8' }).trim()}/@playwright/cli/package.json`;
const { chromium, devices } = createRequire(ROOT)('playwright');

const [BASE, ROUTES, STATES, RUNS = '3'] = process.argv.slice(2);
const routes = JSON.parse(fs.readFileSync(ROUTES, 'utf8'));
const host = new URL(BASE).host;
const third = u => /^https?:/.test(u) && new URL(u).host !== host && !/localhost|127\.0\.0\.1/.test(u);
const browser = await chromium.launch({ channel: 'chrome' });
const KEYS = ['fcpMs', 'lcpMs', 'tbtMs', 'longTasks', 'thirdPartyJsKB', 'thirdPartyKB', 'thirdPartyReq'];
const out = [];
for (const { role, path } of routes) {
  const runs = [];
  for (let i = 0; i < +RUNS; i++) {
    const ctx = await browser.newContext({ ...devices['Pixel 7'], serviceWorkers: 'block',
      ...(role !== 'guest' ? { storageState: `${STATES}/${role}.json` } : {}) });
    const page = await ctx.newPage();
    const cdp = await ctx.newCDPSession(page);
    await cdp.send('Network.enable');
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
    const reqs = new Map();
    cdp.on('Network.requestWillBeSent', e => reqs.set(e.requestId, { url: e.request.url, type: e.type, bytes: 0 }));
    cdp.on('Network.loadingFinished', e => { const r = reqs.get(e.requestId); if (r) r.bytes = e.encodedDataLength; });
    await page.addInitScript(() => {
      window.__tbt = 0; window.__lt = 0; window.__lcp = 0; window.__fcp = 0;
      new PerformanceObserver(l => l.getEntries().forEach(e => { window.__tbt += Math.max(0, e.duration - 50); window.__lt++; }))
        .observe({ type: 'longtask', buffered: true });
      new PerformanceObserver(l => l.getEntries().forEach(e => { window.__lcp = e.startTime; }))
        .observe({ type: 'largest-contentful-paint', buffered: true });
      new PerformanceObserver(l => l.getEntries().forEach(e => { if (e.name === 'first-contentful-paint') window.__fcp = e.startTime; }))
        .observe({ type: 'paint', buffered: true });
    });
    await page.goto(BASE + path).catch(() => {});
    await page.waitForTimeout(13000);
    const r = await page.evaluate(() => ({ fcpMs: Math.round(window.__fcp), lcpMs: Math.round(window.__lcp), tbtMs: Math.round(window.__tbt), longTasks: window.__lt }))
      .catch(() => ({ fcpMs: null, lcpMs: null, tbtMs: null, longTasks: null }));
    const t = [...reqs.values()].filter(x => third(x.url));
    r.thirdPartyJsKB = +(t.filter(x => x.type === 'Script').reduce((s, x) => s + x.bytes, 0) / 1024).toFixed(1);
    r.thirdPartyKB = +(t.reduce((s, x) => s + x.bytes, 0) / 1024).toFixed(1);
    r.thirdPartyReq = t.length;
    r.finalPath = page.url().replace(BASE, '');
    runs.push(r);
    await ctx.close();
  }
  // fixed keys: a run whose evaluate failed (nulls) must not drop a metric from the median
  const median = Object.fromEntries(KEYS.map(k => {
    const v = runs.map(r => r[k]).filter(x => x !== null).sort((a, b) => a - b);
    return [k, v.length ? v[Math.floor((v.length - 1) / 2)] : null];
  }));
  // a role that lands on /auth/* measured the login page, not the route: its saved state is dead (a Log Out ends it)
  const loginLost = role !== 'guest' && runs.some(r => r.finalPath.startsWith('/auth/'));
  out.push({ role, path, finalPath: runs[0].finalPath, loginLost, median, runs });
  console.error(`  ${role} ${path}: FCP ${median.fcpMs} ms · LCP ${median.lcpMs} ms · TBT ${median.tbtMs} ms · 3p JS ${median.thirdPartyJsKB} KB`);
}
await browser.close();
console.log(JSON.stringify(out, null, 1));
