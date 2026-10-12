import type { Page } from '@playwright/test';
import { test, expect, asRole } from '../fixtures/test.js';
import { countyLabel, programByName, targetAreaUrl, watchWrites } from './automatch-setup-wizard.helpers.js';

test.use(asRole('wholesaler'));

const OWNER_REMOVED = 'Automatch owner was removed';

test.beforeEach(async ({ page, allowRuntimeFailure }) => {
  allowRuntimeFailure(/\/api\/v2\/cart\/summary/, 'pre-existing 502 from the monorepo gateway — unrelated to AutoMatch');
  allowRuntimeFailure(/hs-scripts\.com|favicon-test|clarity|googletag|doubleclick|stripe/, 'third-party / dev-only assets unrelated to AutoMatch');
  allowRuntimeFailure(/\/api\/subscriptions\/[0-9a-f]{24}/, 'the mocked 422 owner-removed PATCH is the scenario under test');
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto('/auto-match');
});

/** Draft "AutoMatch #7" with an empty target area, whose autosave the backend refuses — all through page.route, no DB write. */
async function openRefusedDraft(page: Page) {
  const program = await programByName(page, 'AutoMatch #7');
  expect(program.active).toBe(false);
  const exact = new RegExp(`/api/subscriptions/${program._id}(\\?.*)?$`);
  // the wizard loads the draft through GET /subscriptions/id/<id>; saves go to PATCH /subscriptions/<id>
  await page.route(new RegExp(`/api/subscriptions/id/${program._id}(\\?.*)?$`), async (route) => {
    const res = await route.fetch();
    const body = await res.json();
    await route.fulfill({ response: res, json: { ...body, states: [], counties: [] } });
  });
  await page.route(exact, async (route) => {
    if (route.request().method() === 'PATCH') return route.fulfill({ status: 422, json: { message: OWNER_REMOVED } });
    return route.continue();
  });
  const writes = watchWrites(page, program._id);
  await page.goto(targetAreaUrl(program._id));
  const stepError = page.getByTestId('automatch-step-error');
  await expect(page.getByRole('heading', { name: 'Set your target area' })).toBeVisible();
  await expect(stepError).toHaveCount(0);
  const refused = page.waitForResponse((r) => r.request().method() === 'PATCH' && exact.test(r.url()));
  await page.getByRole('button', { name: /^Alabama/ }).click();
  await countyLabel(page, 'Autauga').click();
  expect((await refused).status()).toBe(422);
  return { writes, stepError };
}

test.describe('Failed autosave surfaces the backend message as the step error', () => {
  test('Browser — county autosave refused by the backend', async ({ page }) => {
    const { writes, stepError } = await openRefusedDraft(page);
    expect(writes).toHaveLength(1);
    await expect(stepError).toHaveText(OWNER_REMOVED);
    await expect(page.getByRole('alert').filter({ hasText: OWNER_REMOVED }).first()).toBeVisible();
  });
});

test.describe('Continue never replaces a pending save error with the target-area validation text', () => {
  test('Browser — Continue after the refused autosave', async ({ page }) => {
    const { writes, stepError } = await openRefusedDraft(page);
    await expect(stepError).toHaveText(OWNER_REMOVED);
    const before = writes.length;
    await page.getByRole('button', { name: /^Continue/ }).click();
    await expect(stepError).toHaveText(OWNER_REMOVED);
    await expect(page.getByText('Select at least one county')).toHaveCount(0);
    await expect(page.getByRole('heading', { name: 'Set your target area' })).toBeVisible();
    expect(writes).toHaveLength(before);
  });
});
