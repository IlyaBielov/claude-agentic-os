import { test, expect, asRole } from '../fixtures/test.js';

test.use(asRole('wholesaler'));

const LIST = /\/api\/subscriptions\/(all|user-list)\?/;

test.beforeEach(async ({ page, allowRuntimeFailure }) => {
  allowRuntimeFailure(/\/api\/v2\/cart\/summary/, 'pre-existing 502 from the monorepo gateway — unrelated to AutoMatch');
  allowRuntimeFailure(/hs-scripts\.com|favicon-test|clarity|googletag|doubleclick|stripe/, 'third-party / dev-only assets unrelated to AutoMatch');
  await page.setViewportSize({ width: 1440, height: 900 });
});

test.describe('Add target area opens the editor on the Target Area step', () => {
  test('Deep link lands on Target Area', async ({ page }) => {
    // No dev program is active-without-geo, so the list response is patched in the browser (no DB write).
    await page.route(LIST, async (route) => {
      const res = await route.fetch();
      const json = await res.json();
      for (const d of json.docs ?? []) {
        if (d.name === 'AutoMatch #1') Object.assign(d, { active: true, states: [], counties: [], zips: [], top_cities: null });
      }
      await route.fulfill({ response: res, json });
    });
    await page.goto('/auto-match');

    const card = page.locator('app-automatch-program-card').filter({ has: page.getByRole('heading', { name: 'AutoMatch #1' }) });
    await expect(card.getByTestId('automatch-issue-title')).toHaveText('No target area selected');
    // Control: an unmocked active program with usable geo is untouched.
    const control = page.locator('app-automatch-program-card').filter({ has: page.getByRole('heading', { name: 'AutoMatch #6' }) });
    await expect(control).toContainText('Active');
    await expect(control.getByTestId('automatch-issue-title')).toHaveCount(0);
    await card.getByTestId('automatch-add-target-area').click();

    await page.waitForURL(/\/auto-match\/[0-9a-f]{24}\?/);
    const url = new URL(page.url());
    expect(url.searchParams.get('step')).toBe('target-area');
    expect(url.searchParams.get('edit')).toBe('true');
    await expect(page.getByRole('dialog')).toHaveCount(0);
    await expect(page.getByRole('heading', { name: 'Set your target area' })).toBeVisible();
  });
});
