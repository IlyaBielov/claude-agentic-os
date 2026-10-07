import { test, expect, asRole } from '../fixtures/test.js';

test.use(asRole('admin'));

test.describe('County section follows the drafted State on AutoMatch', () => {
  test('QA path — Status applied, no State, County absent', async ({ page, allowRuntimeFailure }) => {
    allowRuntimeFailure(/hs-scripts\.com/, 'third-party HubSpot script blocked by ORB — not this app');
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/auto-match');

    // Status applied from the top bar, no State chosen anywhere.
    await page.getByRole('button', { name: 'Status', exact: true }).click();
    await page.getByRole('option', { name: 'Not active' }).click();
    await page.getByRole('button', { name: 'All filters' }).click();

    const county = page.getByTestId('filters-field-county_slugs');
    const state = page.getByTestId('filters-field-state');
    const zips = page.getByTestId('filters-field-use_zips');
    await expect(state).toBeVisible();
    await expect(county).toHaveCount(0);

    // Drafting a State brings County in underneath it.
    await state.locator('istl-select').first().click();
    await page.keyboard.type('Georgia');
    await page.getByRole('option', { name: 'Georgia' }).first().click();
    await page.getByRole('heading', { name: 'All filters' }).click();
    await expect(county).toBeVisible();

    // ZIP mode replaces State and County; leaving it brings State back, County stays gone until a State is drafted.
    const useZips = zips.locator('app-filters-chip-group').getByRole('checkbox').or(zips.locator('app-filters-chip-group').getByRole('button')).first();
    await useZips.click();
    await expect(state).toHaveCount(0);
    await expect(county).toHaveCount(0);
    await useZips.click();
    await expect(state).toBeVisible();

    // Draft State again and apply: states=GA is sent, county is not.
    await state.locator('istl-select').first().click();
    await page.keyboard.type('Georgia');
    await page.getByRole('option', { name: 'Georgia' }).first().click();
    await page.getByRole('heading', { name: 'All filters' }).click();
    await expect(county).toBeVisible();

    const listRequest = page.waitForRequest((r) => /\/api\/subscriptions\/all\?/.test(r.url()) && /states=GA/.test(r.url()));
    await page.getByRole('button', { name: /Show results/ }).click();
    const url = new URL((await listRequest).url());
    expect(url.searchParams.get('states')).toBe('GA');
    expect(url.searchParams.has('county')).toBe(false);
  });
});
