import { test, expect, asRole } from '../fixtures/test.js';
import { loadAllSmokePages } from './static-assets.helpers.js';

/**
 * PENDING — ISTL-7707: image assets. Runs only under `e2e.sh run static-assets --key ISTL-7707`;
 * /dev-spec-sync promotes it with the delta.
 */

test.use(asRole('wholesaler'));

test.describe('Key pages request no missing image asset', () => {
  test.setTimeout(240_000);

  test('Smoke pages request no missing image asset', async ({ browser, baseURL }) => {
    const results = await loadAllSmokePages(browser, baseURL!);
    for (const r of results) {
      expect(r.statuses.filter((s) => s === 404), `404 under /assets/img/ on ${r.path}`).toEqual([]);
      expect(
        r.consoleErrors.filter((e) => e.includes('assets/img')),
        `console error naming assets/img on ${r.path}`,
      ).toEqual([]);
    }
  });

  test('Image capture sees successful asset responses', async ({ browser, baseURL }) => {
    const results = await loadAllSmokePages(browser, baseURL!);
    const all = results.flatMap((r) => r.statuses);
    expect(all.filter((s) => s === 200).length, 'at least one 200 under /assets/img/ across the six pages').toBeGreaterThanOrEqual(1);
  });
});
