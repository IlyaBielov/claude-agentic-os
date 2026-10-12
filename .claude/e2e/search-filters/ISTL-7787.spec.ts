import { test, expect, asRole } from '../fixtures/test.js';
import { exposeYearBuiltFilter, excusePreExisting, LEADS_LIST, LEADS_ROUTE, openLeadsSettled, openMoreFilters } from './search-filters.helpers.js';

/**
 * PENDING — ISTL-7787: Year built filter. Runs only under `e2e.sh run search-filters --key ISTL-7787`;
 * /dev-spec-sync promotes it with the delta.
 */

const YEAR_KEY = 'lead_details[year]';

test.describe('Year built request payload and chip', () => {
  test.use(asRole('wholesaler'));

  test('URL round trip restores the selection', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await exposeYearBuiltFilter(page);
    await openLeadsSettled(page);
    await openMoreFilters(page);

    const handle = page.getByTestId('filters-range-year-built-max-handle');
    await handle.focus();
    await page.keyboard.press('ArrowLeft'); // boundary 8 -> 7: `2010`
    await expect(handle).toHaveAttribute('aria-valuenow', '7');
    await page.getByTestId('filters-more-apply').click();

    await expect(page).toHaveURL((url) => (url.searchParams.get(YEAR_KEY) ?? '').endsWith('2000-2010'));
    expect(new URL(page.url()).searchParams.get(YEAR_KEY)).not.toContain('2010-2025');
    await expect(page.locator('.chip').filter({ hasText: 'Year built: <1900 - 2010' }).first()).toBeVisible();

    await page.reload();
    await expect(page.locator('.chip').filter({ hasText: 'Year built: <1900 - 2010' }).first()).toBeVisible();
    await openMoreFilters(page);
    await expect(page.getByTestId('filters-range-year-built-max-handle')).toHaveAttribute('aria-valuenow', '7');
  });

  test('Leads request carries the key', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await exposeYearBuiltFilter(page);
    await openLeadsSettled(page);
    await openMoreFilters(page);

    const handle = page.getByTestId('filters-range-year-built-max-handle');
    await handle.focus();
    await page.keyboard.press('ArrowLeft');
    await expect(handle).toHaveAttribute('aria-valuenow', '7');

    const request = page.waitForRequest(
      (r) => r.method() === 'POST' && LEADS_LIST.test(r.url()) && (r.postData() ?? '').includes(YEAR_KEY),
    );
    await page.getByTestId('filters-more-apply').click();
    const body = (await request).postDataJSON();

    const buckets = String(body[YEAR_KEY]).split(';');
    expect(buckets[0]).toBe('1800-1900');
    expect(buckets.at(-1)).toBe('2000-2010');
    expect(buckets).not.toContain('2010-2025');
    expect(String(body[YEAR_KEY])).not.toMatch(/<1900|2010\+/);
  });
});
